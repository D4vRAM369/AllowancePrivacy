import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:budget_simple/backup/backup_crypto.dart';
import 'package:budget_simple/backup/backup_platform.dart';
import 'package:budget_simple/backup/backup_service.dart';
import 'package:budget_simple/backup/data_transfer.dart';
import 'package:budget_simple/database/tables.dart';
import 'package:budget_simple/struct/database_global.dart' as globals;
import 'package:budget_simple/voice/voice_platform.dart';
import 'package:budget_simple/widgets/transaction_entry.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stand-in for Keystore: reversible, and visibly different from the input.
class FakeVoice extends VoicePlatform {
  bool broken = false;
  static Uint8List flip(Uint8List b) =>
      Uint8List.fromList([for (final x in b) x ^ 0x5A]);
  @override
  Future<Uint8List> seal(Uint8List plain) async {
    // Only audio fails; the 32-byte backup key stays readable.
    if (broken && plain.length > 100) {
      throw PlatformException(code: 'voice_failed');
    }
    return flip(plain);
  }

  @override
  Future<Uint8List> unseal(Uint8List sealed) => seal(sealed);
}

class FakePlatform extends BackupPlatform {
  @override
  Future<Map<String, dynamic>> status() async => {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const password = 'long-passphrase-test';
  final audio = Uint8List.fromList(
      [0xFF, 0xF1, ...List.generate(3000, (i) => i * 7 % 256)]);
  final day = DateTime.utc(2026, 10, 2);
  late TransactionsDatabase db;
  late SharedPreferences prefs;
  late FakeVoice voice;
  late BackupService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = TransactionsDatabase(NativeDatabase.memory());
    globals.database = db;
    globals.currencyIcon = '€';
    globals.language = 'es';
    globals.dataSetTranslationsApp = {};
    voice = FakeVoice();
    service = BackupService(db, prefs, voice: voice, platform: FakePlatform());
    await service.saveVault(await BackupCrypto.createVault(password));
    await db.into(db.spendingLimit).insert(SpendingLimitCompanion.insert(
        id: const Value(1),
        amount: 500,
        dateCreated: Value(day),
        dateCreatedUntil: Value(day.add(const Duration(days: 30)))));
    await db.into(db.transactions).insert(TransactionsCompanion.insert(
        id: const Value(7), name: 'Cena', amount: 12, dateCreated: Value(day)));
    await db.setVoiceNote(7, FakeVoice.flip(audio), 2500);
    await db.saveSubscription(SubscriptionsCompanion.insert(
        name: 'Gym',
        amount: 30,
        category: 'health',
        icon: 'gym',
        frequency: 'monthly',
        nextDate: DateTime(2099, 1, 31),
        anchorDay: 31));
  });
  // Widget tests leave stream callbacks in fake time, which close() awaits.
  tearDown(
      () => db.close().timeout(const Duration(seconds: 1), onTimeout: () {}));

  test('encrypted copy restores audio, subscriptions and links', () async {
    final bytes = await service.createBackup(encrypted: true);
    expect(BackupCrypto.isEncrypted(bytes), isTrue);
    expect(utf8.decode(bytes), isNot(contains(base64.encode(audio))));
    final parsed = await service.parseBackup(bytes, password: password);
    await db.delete(db.voiceNotes).go();
    await db.delete(db.transactions).go();
    await db.delete(db.subscriptions).go();
    await service.restore(parsed);
    expect((await db.getTransaction(7)).voiceMs, 2500);
    // At rest it is sealed again, never the playable bytes.
    expect(await db.getVoiceNote(7), FakeVoice.flip(audio));
    final sub = (await db.select(db.subscriptions).get()).single;
    expect((sub.icon, sub.category, sub.anchorDay), ('gym', 'health', 31));
    expect((await db.watchUpcoming().first).single.subscriptionId, sub.id);
  });

  test('readable copy never contains audio', () async {
    final text = utf8.decode(await service.createBackup());
    expect(text, contains('Cena'));
    expect(text, isNot(contains('voice')));
    expect(
        (await service.parseBackup(Uint8List.fromList(utf8.encode(text))))
            .subscriptions
            .single
            .name,
        'Gym');
  });

  test('unreadable audio is reported and does not block the copy', () async {
    voice.broken = true;
    final bytes = await service.createBackup(encrypted: true);
    expect(service.omittedVoices, 1);
    final parsed = await service.parseBackup(bytes, password: password);
    expect(parsed.transactions.first.name, 'Cena');
    expect(parsed.transactions.first.voice, isNull);
  });

  test('sealing failure during restore leaves current data intact', () async {
    final parsed = await service.parseBackup(
        await service.createBackup(encrypted: true),
        password: password);
    voice.broken = true;
    await expectLater(service.restore(parsed), throwsA(anything));
    expect(await db.getVoiceNote(7), isNotNull);
  });

  test('version 1 copies still open; invalid audio is rejected', () async {
    final json = (await service.snapshot()).toJson();
    final v1 = {
      ...json,
      'version': 1,
      'schemaVersion': 1,
      'transactions': [
        {
          'id': 1,
          'name': 'Vieja',
          'amount': 3,
          'date': '2026-10-02T00:00:00.000Z'
        }
      ]
    }..remove('subscriptions');
    expect(BackupData.fromJson(v1).transactions.single.name, 'Vieja');
    final row = (v1['transactions'] as List).single as Map<String, dynamic>;
    for (final bad in [
      {
        'voice': base64.encode([1, 2, 3, 4, 5, 6, 7, 8]),
        'voiceMs': 10
      },
      {'voice': base64.encode(audio)},
      {'category': 'desconocida'},
      {'subscriptionId': 44},
    ]) {
      expect(
          () => BackupData.fromJson({
                ...v1,
                'transactions': [
                  {...row, ...bad}
                ]
              }),
          throwsFormatException);
    }
  });

  test('quota keeps every note inside one backup; deletion is complete',
      () async {
    await expectLater(db.setVoiceNote(7, Uint8List(maxVoiceBytes + 1), 1000),
        throwsA(isA<VoiceQuotaException>()));
    expect((await db.getTransaction(7)).voiceMs, 2500);
    await db.deleteTransaction(7);
    expect(await db.getVoiceNote(7), isNull);
  });

  test('a full voice quota fits the encrypted format limits', () {
    const plain = maxVoiceBytes * 4 ~/ 3;
    expect(plain, lessThan(BackupCrypto.maxPlainBytes - 7 * 1024 * 1024));
    expect(BackupCrypto.maxPlainBytes * 4 ~/ 3 + 1024,
        lessThan(BackupCrypto.maxFileBytes));
  });

  test('version 1 database upgrades without losing movements', () async {
    final dir = await Directory.systemTemp.createTemp('migration');
    final file = File('${dir.path}/db.sqlite');
    // Exact schema shipped in 0.2.0; setup runs before Drift migrates.
    final old = TransactionsDatabase(NativeDatabase(file, setup: (raw) {
      raw
        ..execute('CREATE TABLE "transactions" ("id" INTEGER NOT NULL PRIMARY '
            'KEY AUTOINCREMENT, "name" TEXT NOT NULL, "amount" REAL NOT NULL, '
            '"date_created" INTEGER NOT NULL)')
        ..execute('CREATE TABLE "spending_limit" ("id" INTEGER NOT NULL '
            'PRIMARY KEY AUTOINCREMENT, "amount" REAL NOT NULL, "date_created" '
            'INTEGER NOT NULL, "date_created_until" INTEGER NOT NULL)')
        ..execute(
            "INSERT INTO transactions VALUES (3, 'Real', 4.5, 1760000000)")
        ..execute('PRAGMA user_version = 1');
    }));
    final row = await old.getTransaction(3);
    expect((row.name, row.amount, row.voiceMs), ('Real', 4.5, null));
    await old.setVoiceNote(3, audio, 900);
    expect(await old.getVoiceNote(3), audio);
    expect(await old.select(old.subscriptions).get(), isEmpty);
    await old.close();
    await dir.delete(recursive: true);
  });

  group('dialog', () {
    late List<String> calls;
    Future<void> settle(WidgetTester tester) async {
      // The database replies in real time and widgets in fake time: alternate.
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    Future<void> open(WidgetTester tester, {bool allowed = true}) async {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(VoicePlatform.channel, (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'requestPermission' => allowed,
          'stop' => {
              'sealed': Uint8List.fromList([9, 9, 9]),
              'ms': 4000
            },
          _ => null,
        };
      });
      await tester.runAsync(() => db.deleteVoiceNote(7));
      final tx = (await tester.runAsync(() => db.getTransaction(7)))!;
      await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: TransactionEntry(transaction: tx))));
      await tester.tap(find.text('Cena'));
      await tester.pumpAndSettle();
    }

    testWidgets('records, blocks dismissal meanwhile and stores sealed audio',
        (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Grabar nota de voz'));
      await settle(tester);
      expect(find.textContaining('Grabando'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Grabando'), findsOneWidget);
      await tester.tap(find.byTooltip('Detener y guardar'));
      await settle(tester);
      expect(find.text('0:00 / 0:04'), findsOneWidget);
      expect(await tester.runAsync(() => db.getVoiceNote(7)), [9, 9, 9]);
      expect(calls, ['requestPermission', 'start', 'stop']);
    });

    testWidgets('stops and saves by itself at the limit', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Grabar nota de voz'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 61));
      await settle(tester);
      expect(calls.last, 'stop');
      expect(find.text('0:00 / 0:04'), findsOneWidget);
      // The full recording is kept, not discarded.
      expect(await tester.runAsync(() => db.getVoiceNote(7)), [9, 9, 9]);
      expect(calls, isNot(contains('cancel')));
    });

    testWidgets('denied permission explains itself and records nothing',
        (tester) async {
      await open(tester, allowed: false);
      await tester.tap(find.byTooltip('Grabar nota de voz'));
      await settle(tester);
      expect(find.textContaining('Sin permiso de micrófono'), findsOneWidget);
      expect(calls, ['requestPermission']);
    });

    testWidgets('inline player pauses, seeks, resumes and ends',
        (tester) async {
      await open(tester);
      final log = <String>[];
      var ended = Completer<void>();
      var ms = 1000;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(VoicePlatform.channel, (call) async {
        final args = call.arguments as Map?;
        switch (call.method) {
          case 'stop':
            return {
              'sealed': Uint8List.fromList([9]),
              'ms': 4000
            };
          case 'requestPermission':
            return true;
          case 'progress':
            return {'ms': ms, 'total': 4000};
          case 'play':
            log.add('play ${args!['from']}');
            await ended.future;
          case 'seek':
            ms = args!['ms'] as int;
            log.add('seek');
          case 'stopPlayback':
            log.add('stopPlayback');
            if (!ended.isCompleted) ended.complete();
          case 'pause' || 'resume':
            log.add(call.method);
        }
        return null;
      });
      await tester.tap(find.byTooltip('Grabar nota de voz'));
      await settle(tester);
      await tester.tap(find.byTooltip('Detener y guardar'));
      await settle(tester);

      await tester.tap(find.byTooltip('Reproducir nota de voz'));
      await settle(tester);
      expect(find.text('0:01 / 0:04'), findsOneWidget);
      await tester.tap(find.byTooltip('Pausar'));
      await settle(tester);
      // Tapping the middle of the bar moves there and stays paused.
      await tester.tap(find.byType(Slider));
      await settle(tester);
      expect(ms, closeTo(2000, 100));
      expect(find.byTooltip('Reanudar'), findsOneWidget);
      await tester.tap(find.byTooltip('Reanudar'));
      await settle(tester);
      expect(log, ['play 0', 'pause', 'seek', 'resume']);
      ended.complete();
      await settle(tester);
      expect(find.text('0:00 / 0:04'), findsOneWidget);

      // From rest, the bar starts there; closing the dialog stops the audio.
      ended = Completer<void>();
      log.clear();
      await tester.tap(find.byType(Slider));
      await settle(tester);
      expect(int.parse(log.single.split(' ').last), closeTo(2000, 100));
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(log.last, 'stopPlayback');
      expect(tester.takeException(), isNull);
    });

    testWidgets('clock edits date and time only', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Cambiar fecha y hora'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pump();
      await settle(tester);
      final row = (await tester.runAsync(() => db.getTransaction(7)))!;
      expect((row.dateCreated.month, row.dateCreated.day), (10, 15));
      expect((row.name, row.amount), ('Cena', 12));
      expect(find.textContaining('Oct 15, 2026'), findsWidgets);
    });
  });
}
