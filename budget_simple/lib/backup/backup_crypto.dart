import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// What a new backup password produces. [header] travels in every copy; [code]
/// is shown once and never stored.
typedef BackupVault = ({Uint8List key, String header, String code});

/// Portable encrypted backups. Only this bounded, versioned format is accepted.
/// The password is never persisted here; Android protects AutoBackup material.
class BackupCrypto {
  // Plain limit fits maxVoiceBytes in base64 plus movements; file limit fits
  // that again in base64. BackupBridge.kt MAX_BYTES must match maxFileBytes.
  static const maxFileBytes = 36 * 1024 * 1024;
  static const maxPlainBytes = 24 * 1024 * 1024;
  static const _format = 'allowance-privacy-encrypted';
  static const _memory = 19456;
  static const _iterations = 2;
  static const _parallelism = 1;

  static const maxHint = 100;
  // Crockford base32: no I, L, O or U, so a handwritten code reads one way.
  static const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const _codeLength = 28; // 140 random bits

  /// Version 2: a random key encrypts the copies and is itself wrapped twice,
  /// under the password and under a random recovery code. Either opens them.
  static Future<BackupVault> createVault(String password,
      {String hint = ''}) async {
    _checkExportPassword(password);
    if (!validHint(hint, password)) throw ArgumentError('Pista no válida.');
    return Isolate.run(() async {
      final key = _random(32);
      final random = Random.secure();
      final code =
          List.generate(_codeLength, (_) => _alphabet[random.nextInt(32)])
              .join();
      return (
        key: key,
        header: jsonEncode({
          'format': _format,
          'version': 2,
          'kdf': _kdf,
          'cipher': 'AES-256-GCM',
          'hint': hint,
          'slots': {
            'password': await _wrap(key, password, 'password'),
            'code': await _wrap(key, code, 'code'),
          },
        }),
        code: [
          for (var i = 0; i < _codeLength; i += 4) code.substring(i, i + 4)
        ].join('-'),
      );
    });
  }

  /// The hint is readable by anyone holding the file: it must not give the
  /// password away.
  static bool validHint(String hint, String password) =>
      hint.length <= maxHint &&
      !hint.toLowerCase().contains(password.toLowerCase());

  static Future<Uint8List> encryptWithVault(
      Uint8List plain, Uint8List key, String header) async {
    _checkPlain(plain);
    if (key.length != 32) throw ArgumentError('Clave no válida.');
    return Isolate.run(() async {
      final fields = jsonDecode(header) as Map<String, dynamic>;
      final box = await AesGcm.with256bits().encrypt(plain,
          secretKey: SecretKey(key),
          nonce: _random(12),
          aad: utf8.encode(jsonEncode(fields)));
      return Uint8List.fromList(utf8.encode(jsonEncode({
        ...fields,
        'nonce': base64.encode(box.nonce),
        'ciphertext': base64.encode(box.cipherText),
        'tag': base64.encode(box.mac.bytes),
      })));
    });
  }

  /// Identifies which password a stored header belongs to.
  static Uint8List vaultSalt(String header) =>
      base64.decode(jsonDecode(header)['slots']['password']['salt'] as String);

  static String vaultHint(String header) =>
      jsonDecode(header)['hint'] as String;

  /// Not authenticated until the copy is opened: show it as plain text only.
  static String hintOf(Uint8List file) => _parse(file)['hint'] as String? ?? '';

  static const _kdf = {
    'name': 'argon2id',
    'memory': _memory,
    'iterations': _iterations,
    'parallelism': _parallelism,
  };

  static List<int> _slotAad(String slot) => utf8.encode('$_format:v2:$slot');

  static Future<Map<String, String>> _wrap(
      Uint8List key, String secret, String slot) async {
    final salt = _random(16);
    final wrapping = await _derive(secret, salt);
    final box = await AesGcm.with256bits().encrypt(key,
        secretKey: SecretKey(wrapping),
        nonce: _random(12),
        aad: _slotAad(slot));
    wrapping.fillRange(0, wrapping.length, 0);
    return {
      'salt': base64.encode(salt),
      'nonce': base64.encode(box.nonce),
      'key': base64.encode(box.cipherText),
      'tag': base64.encode(box.mac.bytes),
    };
  }

  static Future<List<int>?> _unwrap(
      Map<String, dynamic> slot, String secret, String name) async {
    final wrapping = await _derive(secret, _decode(slot['salt'], 16));
    try {
      return await AesGcm.with256bits().decrypt(
          SecretBox(_decode(slot['key'], 32),
              nonce: _decode(slot['nonce'], 12),
              mac: Mac(_decode(slot['tag'], 16))),
          secretKey: SecretKey(wrapping),
          aad: _slotAad(name));
    } on SecretBoxAuthenticationError {
      return null;
    } finally {
      wrapping.fillRange(0, wrapping.length, 0);
    }
  }

  /// Accepts any case, spaces or dashes, and the usual O/0 and I/L/1 mix-ups.
  static String? _normalizeCode(String input) {
    final code = input
        .toUpperCase()
        .replaceAll(RegExp(r'[\s-]'), '')
        .replaceAll('O', '0')
        .replaceAll(RegExp('[IL]'), '1');
    return code.length == _codeLength &&
            code.split('').every(_alphabet.contains)
        ? code
        : null;
  }

  static Future<Uint8List> _openVault(
      Map<String, dynamic> envelope, String secret) async {
    final slots = envelope['slots'] as Map<String, dynamic>;
    final code = _normalizeCode(secret);
    final key = await _unwrap(slots['password'], secret, 'password') ??
        (code == null ? null : await _unwrap(slots['code'], code, 'code'));
    if (key == null) {
      throw const FormatException('Copia no válida o contraseña incorrecta.');
    }
    final header = {...envelope}
      ..remove('nonce')
      ..remove('ciphertext')
      ..remove('tag');
    try {
      return Uint8List.fromList(await AesGcm.with256bits().decrypt(
          SecretBox(_decode(envelope['ciphertext'], null),
              nonce: _decode(envelope['nonce'], 12),
              mac: Mac(_decode(envelope['tag'], 16))),
          secretKey: SecretKey(key),
          aad: utf8.encode(jsonEncode(header))));
    } on SecretBoxAuthenticationError {
      throw const FormatException('Copia no válida o contraseña incorrecta.');
    }
  }

  /// Version 1 (password only). The app now writes version 2; this stays as the
  /// reference for the old copies [decrypt] must keep opening.
  static Future<Uint8List> encrypt(Uint8List plain, String password) async {
    _checkExportPassword(password);
    _checkPlain(plain);
    return Isolate.run(() async {
      final salt = _random(16);
      final key = await _derive(password, salt);
      try {
        return await _encrypt(plain, key, salt);
      } finally {
        key.fillRange(0, key.length, 0);
      }
    });
  }

  static Future<Uint8List> decrypt(Uint8List file, String password) async {
    if (file.length > maxFileBytes || password.length > 1024) {
      throw const FormatException('Copia no válida o contraseña incorrecta.');
    }
    // Reject hostile KDF parameters before reserving Argon2's memory.
    final envelope = _parse(file);
    if (envelope['version'] == 2) {
      return Isolate.run(() => _openVault(envelope, password));
    }
    return Isolate.run(() async {
      final salt = _decode(envelope['kdf']['salt'], 16);
      final key = await _derive(password, salt);
      try {
        final box = SecretBox(
          _decode(envelope['ciphertext'], null),
          nonce: _decode(envelope['nonce'], 12),
          mac: Mac(_decode(envelope['tag'], 16)),
        );
        final plain = await AesGcm.with256bits().decrypt(
          box,
          secretKey: SecretKey(key),
          aad: _aad(salt),
        );
        if (plain.length > maxPlainBytes) {
          throw const FormatException('Copia demasiado grande.');
        }
        return Uint8List.fromList(plain);
      } on SecretBoxAuthenticationError {
        // Do not expose decrypted partial data or distinguish password failures.
        throw const FormatException('Copia no válida o contraseña incorrecta.');
      } finally {
        key.fillRange(0, key.length, 0);
      }
    });
  }

  /// Deterministic entry point used for interop verification, not password storage.
  static Future<Uint8List> deriveKey(String password, Uint8List salt) async {
    if (password.length > 1024 || salt.length != 16) {
      throw ArgumentError('Parámetros de derivación no válidos.');
    }
    return Isolate.run(() => _derive(password, salt));
  }

  static Future<Uint8List> encryptWithMaterial(
      Uint8List plain, Uint8List key, Uint8List salt) async {
    _checkPlain(plain);
    if (key.length != 32 || salt.length != 16) {
      throw ArgumentError('Material de cifrado no válido.');
    }
    return Isolate.run(() => _encrypt(plain, key, salt));
  }

  /// Detection only: import still validates the complete envelope in [decrypt].
  static bool isEncrypted(Uint8List bytes) {
    if (bytes.length > maxFileBytes) return false;
    try {
      final json = jsonDecode(utf8.decode(bytes));
      return json is Map && json['format'] == _format;
    } on FormatException {
      return false;
    }
  }

  /// Same Argon2id cost as backups, off the UI thread (used for the app PIN).
  static Future<Uint8List> deriveInIsolate(String secret, Uint8List salt) =>
      Isolate.run(() => _derive(secret, salt));

  static Future<Uint8List> _derive(String password, Uint8List salt) async {
    final algorithm = Argon2id(
      memory: _memory,
      iterations: _iterations,
      parallelism: _parallelism,
      hashLength: 32,
    );
    final passwordBytes = Uint8List.fromList(utf8.encode(password));
    try {
      final key = await algorithm.deriveKey(
          secretKey: SecretKey(passwordBytes), nonce: salt);
      return Uint8List.fromList(await key.extractBytes());
    } finally {
      passwordBytes.fillRange(0, passwordBytes.length, 0);
    }
  }

  static Future<Uint8List> _encrypt(
      Uint8List plain, Uint8List key, Uint8List salt) async {
    final box = await AesGcm.with256bits().encrypt(
      plain,
      secretKey: SecretKey(key),
      nonce: _random(12),
      aad: _aad(salt),
    );
    return Uint8List.fromList(utf8.encode(jsonEncode({
      ..._header(salt),
      'nonce': base64.encode(box.nonce),
      'ciphertext': base64.encode(box.cipherText),
      'tag': base64.encode(box.mac.bytes),
    })));
  }

  static Map<String, dynamic> _header(Uint8List salt) => {
        'format': _format,
        'version': 1,
        'kdf': {
          'name': 'argon2id',
          'memory': _memory,
          'iterations': _iterations,
          'parallelism': _parallelism,
          'salt': base64.encode(salt),
        },
        'cipher': 'AES-256-GCM',
      };

  static List<int> _aad(Uint8List salt) =>
      utf8.encode(jsonEncode(_header(salt)));

  static Map<String, dynamic> _parse(Uint8List bytes) {
    try {
      final value = jsonDecode(utf8.decode(bytes));
      if (value is Map<String, dynamic> && value['version'] == 2) {
        return _parseVault(value);
      }
      if (value is! Map<String, dynamic> ||
          !_keys(value, {
            'format',
            'version',
            'kdf',
            'cipher',
            'nonce',
            'ciphertext',
            'tag'
          }) ||
          value['format'] != _format ||
          value['version'] is! int ||
          value['version'] != 1 ||
          value['cipher'] != 'AES-256-GCM') {
        throw const FormatException('Cabecera de copia no válida.');
      }
      final kdf = value['kdf'];
      if (kdf is! Map<String, dynamic> ||
          !_keys(
              kdf, {'name', 'memory', 'iterations', 'parallelism', 'salt'}) ||
          kdf['name'] != 'argon2id' ||
          kdf['memory'] is! int ||
          kdf['memory'] != _memory ||
          kdf['iterations'] is! int ||
          kdf['iterations'] != _iterations ||
          kdf['parallelism'] is! int ||
          kdf['parallelism'] != _parallelism) {
        throw const FormatException('Derivación no compatible.');
      }
      _decode(kdf['salt'], 16);
      _decode(value['nonce'], 12);
      _decode(value['tag'], 16);
      final ciphertext = _decode(value['ciphertext'], null);
      if (ciphertext.length > maxPlainBytes) {
        throw const FormatException('Copia demasiado grande.');
      }
      return value;
    } on FormatException {
      throw const FormatException('Copia no válida o contraseña incorrecta.');
    }
  }

  static Map<String, dynamic> _parseVault(Map<String, dynamic> value) {
    final kdf = value['kdf'];
    final slots = value['slots'];
    final hint = value['hint'];
    if (!_keys(value, {
          'format',
          'version',
          'kdf',
          'cipher',
          'hint',
          'slots',
          'nonce',
          'ciphertext',
          'tag'
        }) ||
        value['format'] != _format ||
        value['cipher'] != 'AES-256-GCM' ||
        hint is! String ||
        hint.length > maxHint ||
        kdf is! Map<String, dynamic> ||
        jsonEncode(kdf) != jsonEncode(_kdf) ||
        slots is! Map<String, dynamic> ||
        !_keys(slots, {'password', 'code'})) {
      throw const FormatException('Cabecera de copia no válida.');
    }
    for (final slot in slots.values) {
      if (slot is! Map<String, dynamic> ||
          !_keys(slot, {'salt', 'nonce', 'key', 'tag'})) {
        throw const FormatException('Cabecera de copia no válida.');
      }
      _decode(slot['salt'], 16);
      _decode(slot['nonce'], 12);
      _decode(slot['key'], 32);
      _decode(slot['tag'], 16);
    }
    _decode(value['nonce'], 12);
    _decode(value['tag'], 16);
    if (_decode(value['ciphertext'], null).length > maxPlainBytes) {
      throw const FormatException('Copia demasiado grande.');
    }
    return value;
  }

  static bool _keys(Map<String, dynamic> map, Set<String> keys) =>
      map.length == keys.length && keys.every(map.containsKey);

  static Uint8List _decode(dynamic value, int? length) {
    if (value is! String || value.length > (maxPlainBytes * 4 ~/ 3 + 8)) {
      throw const FormatException('Campo binario no válido.');
    }
    final decoded = base64.decode(value);
    // Canonical encoding avoids alternate encodings of authenticated metadata.
    if (base64.encode(decoded) != value ||
        (length != null && decoded.length != length)) {
      throw const FormatException('Campo binario no válido.');
    }
    return decoded;
  }

  static Uint8List _random(int size) {
    final random = Random.secure();
    return Uint8List.fromList(List.generate(size, (_) => random.nextInt(256)));
  }

  static void _checkExportPassword(String password) {
    if (password.runes.length < 12 || password.length > 1024) {
      throw ArgumentError(
          'La contraseña debe tener entre 12 y 1024 caracteres.');
    }
  }

  static void _checkPlain(Uint8List plain) {
    if (plain.length > maxPlainBytes) {
      throw ArgumentError('La copia supera el límite de 24 MiB.');
    }
  }
}
