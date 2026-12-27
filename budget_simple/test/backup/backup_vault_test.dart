import 'dart:convert';

import 'package:budget_simple/backup/backup_crypto.dart';
import 'package:budget_simple/backup/backup_platform.dart';
import 'package:budget_simple/backup/backup_service.dart';
import 'package:budget_simple/database/tables.dart';
import 'package:budget_simple/pages/backup_password_page.dart';
import 'package:budget_simple/voice/voice_platform.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeVoice extends VoicePlatform {
  String? failure;
  @override
  Future<Uint8List> seal(Uint8List plain) async {
    if (failure != null) throw PlatformException(code: failure!);
    return Uint8List.fromList([for (final b in plain) b ^ 0x5A]);
  }

  @override
  Future<Uint8List> unseal(Uint8List sealed) => seal(sealed);
}

class FakePlatform extends BackupPlatform {
  bool enabled = false;
  bool rejectConfigure = false;
  Map<String, dynamic>? stored;
  Uint8List? written;
  @override
  Future<Map<String, dynamic>> status() async =>
      {'enabled': enabled, 'intervalHours': 168, 'retention': 3};
  @override
  Future<void> configure(Uint8List key, Uint8List salt,
      {required int hours, required int retention}) async {
    if (rejectConfigure) throw PlatformException(code: 'backup_failed');
    expect((hours, retention), (168, 3));
    // Copied: the caller wipes its buffer.
    stored = {'key': Uint8List.fromList(key), 'salt': salt, 'generation': 'g'};
  }

  @override
  Future<Map<String, dynamic>?> material() async => stored == null
      ? null
      : {...stored!, 'key': Uint8List.fromList(stored!['key'] as Uint8List)};
  @override
  Future<void> writeAutomatic(Uint8List bytes, String generation) async =>
      written = bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const password = 'correct horse battery';
  final plain = Uint8List.fromList(utf8.encode('{"budget":1}'));
  late BackupVault vault;
  late Uint8List file;
  setUpAll(() async {
    vault = await BackupCrypto.createVault(password, hint: 'la de siempre');
    file = await BackupCrypto.encryptWithVault(plain, vault.key, vault.header);
  });

  test('password or recovery code opens the copy, however it is typed',
      () async {
    expect(vault.code, matches(RegExp(r'^([0-9A-HJKMNP-TV-Z]{4}-){6}\w{4}$')));
    for (final secret in [
      password,
      vault.code,
      vault.code.toLowerCase().replaceAll('-', ' '),
      vault.code.replaceAll('0', 'O').replaceAll('1', 'l'),
    ]) {
      expect(await BackupCrypto.decrypt(file, secret), plain);
    }
    expect(BackupCrypto.isEncrypted(file), isTrue);
    expect(BackupCrypto.hintOf(file), 'la de siempre');
    final text = utf8.decode(file);
    expect(text, isNot(contains(vault.code)));
    expect(text, isNot(contains(base64.encode(vault.key))));
  });

  test('wrong secrets and any altered field are rejected', () async {
    final other = await BackupCrypto.createVault(password);
    expect(other.code, isNot(vault.code));
    for (final secret in ['otra contraseña larga', other.code, '']) {
      await expectLater(
          BackupCrypto.decrypt(file, secret), throwsFormatException);
    }
    final json = jsonDecode(utf8.decode(file)) as Map<String, dynamic>;
    final slots = json['slots'] as Map<String, dynamic>;
    for (final change in [
      {'hint': 'escribe tu contraseña en otra web'},
      {'hint': 'x' * 101},
      {'extra': 1},
      {
        'slots': {'password': slots['password']}
      },
      {
        'slots': {'password': slots['password'], 'code': slots['password']}
      },
      {
        'kdf': {...json['kdf'] as Map, 'memory': 1 << 30}
      },
    ]) {
      await expectLater(
          BackupCrypto.decrypt(
              Uint8List.fromList(utf8.encode(jsonEncode({...json, ...change}))),
              password),
          throwsFormatException);
    }
  });

  test('hint cannot reveal the password', () {
    expect(
        BackupCrypto.validHint('es CORRECT HORSE BATTERY!', password), false);
    expect(BackupCrypto.validHint('x' * 101, password), false);
    expect(BackupCrypto.validHint('', password), true);
  });

  group('service', () {
    late TransactionsDatabase db;
    late SharedPreferences prefs;
    late FakePlatform platform;
    late FakeVoice voice;
    late BackupService service;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = TransactionsDatabase(NativeDatabase.memory());
      await db.createOrUpdateSpendingLimit(SpendingLimitData(
          id: 1,
          amount: 500,
          dateCreated: DateTime.utc(2026, 10, 1),
          dateCreatedUntil: DateTime.utc(2026, 11, 1)));
      platform = FakePlatform();
      voice = FakeVoice();
      service = BackupService(db, prefs, platform: platform, voice: voice);
    });
    tearDown(() => db.close());

    test('without a password no encrypted copy is produced', () async {
      await expectLater(
          service.createBackup(encrypted: true), throwsStateError);
    });

    test('manual and automatic copies open with password and code', () async {
      platform.enabled = true;
      await service.saveVault(vault);
      await service.runAutomatic();
      for (final copy in [
        await service.createBackup(encrypted: true),
        platform.written!
      ]) {
        for (final secret in [password, vault.code]) {
          expect(
              (await service.parseBackup(copy, password: secret)).budget.amount,
              500);
        }
      }
      // Neither secret nor the raw key stays on the device.
      for (final key in prefs.getKeys()) {
        final value = '${prefs.get(key)}';
        expect(value, isNot(contains(password)));
        expect(value, isNot(contains(vault.code)));
        expect(value, isNot(contains(base64.encode(vault.key))));
      }
    });

    test('a failed change keeps the previous password working', () async {
      platform.enabled = true;
      await service.saveVault(vault);
      platform.rejectConfigure = true;
      await expectLater(
          service.saveVault(await BackupCrypto.createVault('nueva contraseña')),
          throwsA(isA<PlatformException>()));
      await service.runAutomatic();
      expect(
          await BackupCrypto.decrypt(platform.written!, password), isNotEmpty);
    });

    test('AutoBackup never writes a copy nobody could open', () async {
      platform.enabled = true;
      await service.saveVault(vault);
      final old = platform.stored;
      await service
          .saveVault(await BackupCrypto.createVault('nueva contraseña'));
      platform.stored = old; // change interrupted before reaching Android
      await expectLater(service.runAutomatic(), throwsStateError);
      expect(platform.written, isNull);
    });

    testWidgets('panel requires a valid password and saving the code',
        (tester) async {
      Future<void> settle() async {
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)));
          await tester.pump(const Duration(milliseconds: 50));
          if (find.text('Generando…').evaluate().isEmpty) break;
        }
      }

      await tester
          .pumpWidget(MaterialApp(home: BackupPasswordPage(service: service)));
      await tester.enterText(find.byType(TextField).at(0), password);
      await tester.enterText(find.byType(TextField).at(1), password);
      await tester.enterText(find.byType(TextField).at(2), 'es $password');
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      expect(find.textContaining('no puede contener'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(2), 'caballo');
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      await settle();
      expect(find.byType(SelectableText), findsOneWidget);
      FilledButton activate() =>
          tester.widget(find.widgetWithText(FilledButton, 'Activar'))
              as FilledButton;
      expect(activate().onPressed, isNull);
      expect(service.vaultHeader, isNull);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      expect(activate().onPressed, isNotNull);
      await tester.tap(find.text('Activar'));
      await tester.pumpAndSettle();
      expect(BackupCrypto.vaultHint(service.vaultHeader!), 'caballo');
      expect(tester.takeException(), isNull);
    });
  });
}
