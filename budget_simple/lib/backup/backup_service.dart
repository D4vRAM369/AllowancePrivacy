import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:budget_simple/database/tables.dart';
import 'backup_crypto.dart';
import 'backup_platform.dart';
import 'data_transfer.dart';
import '../voice/voice_platform.dart';

/// One logical snapshot, rather than copying a live SQLite/WAL file.
class BackupService {
  BackupService(this.db, this.preferences,
      {BackupPlatform? platform, VoicePlatform? voice})
      : platform = platform ?? BackupPlatform(),
        voice = voice ?? VoicePlatform();
  final TransactionsDatabase db;
  final SharedPreferences preferences;
  final BackupPlatform platform;
  final VoicePlatform voice;

  /// Voice notes the last copy left out because Keystore could not open them.
  /// Movements must stay recoverable even then, but never silently.
  int omittedVoices = 0;
  static const omittedVoicesKey = 'autoBackupOmittedVoices';
  static const preferenceKeys = [
    'currencyIcon',
    'language',
    'themeMode',
    'hapticFeedback'
  ];

  Map<String, Object> _preferences() => {
        for (final key in preferenceKeys)
          if (preferences.get(key) is String || preferences.get(key) is bool)
            key: preferences.get(key) as Object,
      };
  Future<BackupData> snapshot() async {
    final data = await DataTransfer(db).snapshot();
    return BackupData(
        transactions: data.transactions,
        subscriptions: data.subscriptions,
        budget: data.budget,
        preferences: _preferences());
  }

  Future<Uint8List> _encode(BackupData data) async =>
      Uint8List.fromList(utf8.encode(jsonEncode(data.toJson())));

  /// Readable copy, so voice notes stay out of it.
  Future<Uint8List> plainBackup() async => _encode(await snapshot());

  /// Only for bytes that are encrypted right away: includes plain audio.
  Future<Uint8List> _backupWithVoices() async {
    omittedVoices = 0;
    final data = await snapshot();
    final rows = <TransferRow>[];
    for (final row in data.transactions) {
      final sealed =
          row.voiceMs == null ? null : await db.getVoiceNote(row.id!);
      Uint8List? audio;
      if (sealed != null) {
        try {
          audio = await voice.unseal(sealed);
        } catch (_) {
          omittedVoices++;
        }
      }
      rows.add(row.withVoice(audio));
    }
    return _encode(BackupData(
        transactions: rows,
        subscriptions: data.subscriptions,
        budget: data.budget,
        preferences: data.preferences));
  }

  static const _vaultHeaderKey = 'backupVaultHeader';
  static const _vaultKeyKey = 'backupVaultKey';

  /// Android 5 and older has no Keystore for this: valid until the app closes.
  static BackupVault? _sessionVault;

  /// Null until the user sets a backup password.
  String? get vaultHeader =>
      preferences.getString(_vaultHeaderKey) ?? _sessionVault?.header;

  /// Copies made from now on use [vault]; earlier files keep their own
  /// password and code.
  Future<void> saveVault(BackupVault vault) async {
    final String sealed;
    try {
      sealed = base64.encode(await voice.seal(vault.key));
    } on PlatformException catch (e) {
      if (e.code != 'unsupported') rethrow;
      _sessionVault = vault;
      return;
    }
    final before = [
      for (final key in [_vaultHeaderKey, _vaultKeyKey])
        (key, preferences.getString(key))
    ];
    try {
      if (!await preferences.setString(_vaultKeyKey, sealed) ||
          !await preferences.setString(_vaultHeaderKey, vault.header)) {
        throw StateError('No se pudo guardar la contraseña.');
      }
      final status = await platform.status();
      if (status['enabled'] == true) {
        await configureAutomatic(
            hours: status['intervalHours'] as int,
            retention: status['retention'] as int);
      }
    } catch (_) {
      for (final (key, value) in before) {
        value == null
            ? await preferences.remove(key)
            : await preferences.setString(key, value);
      }
      rethrow;
    }
  }

  Future<T> _withVault<T>(
      Future<T> Function(Uint8List key, String header) action) async {
    final header = vaultHeader;
    if (header == null) throw StateError('Falta la contraseña de copias.');
    final sealed = preferences.getString(_vaultKeyKey);
    if (sealed == null) return action(_sessionVault!.key, header);
    final key = await voice.unseal(base64.decode(sealed));
    try {
      return await action(key, header);
    } finally {
      key.fillRange(0, key.length, 0);
    }
  }

  Future<void> configureAutomatic(
          {required int hours, required int retention}) =>
      _withVault((key, header) => platform.configure(
          key, BackupCrypto.vaultSalt(header),
          hours: hours, retention: retention));

  Future<Uint8List> createBackup({bool encrypted = false}) async {
    if (encrypted) {
      final plain = await _backupWithVoices();
      return _withVault(
          (key, header) => BackupCrypto.encryptWithVault(plain, key, header));
    }
    final bytes = await plainBackup();
    if (bytes.length > BackupCrypto.maxPlainBytes) {
      throw const FormatException('La copia supera el límite de 24 MB.');
    }
    return bytes;
  }

  Future<BackupData> parseBackup(Uint8List bytes, {String? password}) async {
    if (bytes.length > BackupCrypto.maxFileBytes) {
      throw const FormatException('El archivo supera el límite de 36 MB.');
    }
    if (BackupCrypto.isEncrypted(bytes)) {
      if (password == null) {
        throw const FormatException('La copia requiere contraseña.');
      }
      bytes = await BackupCrypto.decrypt(bytes, password);
    }
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Formato de copia no reconocido.');
    }
    return BackupData.fromJson(json);
  }

  Future<void> _applyPreferences(Map<String, Object> values) async {
    for (final key in preferenceKeys) {
      final value = values[key];
      final bool ok;
      if (value == null) {
        ok = await preferences.remove(key);
      } else if (value is bool) {
        ok = await preferences.setBool(key, value);
      } else {
        ok = await preferences.setString(key, value as String);
      }
      if (!ok) throw StateError('No se pudieron guardar los ajustes.');
    }
  }

  /// Financial writes are atomic; compensate cosmetic preferences on failure.
  Future<void> restore(BackupData data) async {
    final previous = _preferences();
    // Seal first: if Keystore fails, nothing has been replaced yet.
    final sealed = <int, Uint8List>{
      for (final (index, row) in data.transactions.indexed)
        if (row.voice != null) index: await voice.seal(row.voice!),
    };
    try {
      await db.transaction(() async {
        await DataTransfer(db).restore(data, sealedVoices: sealed);
        await _applyPreferences(data.preferences);
      });
      DataTransfer(db).notifyChanged();
    } catch (_) {
      await _applyPreferences(previous);
      rethrow;
    }
  }

  Future<void> runAutomatic() async {
    final material = await platform.material();
    if (material == null) throw StateError('AutoBackup no está configurado.');
    await preferences.reload();
    final key = material['key'] as Uint8List;
    try {
      final plain = await _backupWithVoices();
      final salt = material['salt'] as Uint8List;
      final header = vaultHeader;
      final Uint8List bytes;
      if (header == null) {
        // Set up before backup passwords had a recovery code (0.2.0).
        bytes = await BackupCrypto.encryptWithMaterial(plain, key, salt);
      } else if (base64.encode(BackupCrypto.vaultSalt(header)) ==
          base64.encode(salt)) {
        bytes = await BackupCrypto.encryptWithVault(plain, key, header);
      } else {
        // Password change half done: a copy now could never be opened.
        throw StateError('AutoBackup se está reconfigurando.');
      }
      await platform.writeAutomatic(bytes, material['generation'] as String);
      await preferences.setInt(omittedVoicesKey, omittedVoices);
    } finally {
      key.fillRange(0, key.length, 0);
    }
  }
}
