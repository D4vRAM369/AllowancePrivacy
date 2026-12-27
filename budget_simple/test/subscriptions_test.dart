import 'package:budget_simple/database/tables.dart';
import 'package:budget_simple/pages/subscriptions_page.dart';
import 'package:budget_simple/pages/upcoming_page.dart';
import 'package:budget_simple/struct/categories.dart';
import 'package:budget_simple/struct/database_global.dart' as globals;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TransactionsDatabase db;
  setUp(() {
    db = TransactionsDatabase(NativeDatabase.memory());
    globals.database = db;
    globals.currencyIcon = '€';
    globals.language = 'es';
    globals.dataSetTranslationsApp = {};
  });
  // Widget tests leave stream callbacks in fake time, which close() awaits.
  tearDown(
      () => db.close().timeout(const Duration(seconds: 1), onTimeout: () {}));

  SubscriptionsCompanion sub(DateTime next, {double amount = 15}) =>
      SubscriptionsCompanion.insert(
          name: 'Netflix',
          amount: amount,
          category: 'streaming',
          icon: 'tv',
          frequency: 'monthly',
          nextDate: next,
          anchorDay: next.day);
  Future<List<Transaction>> rows() async =>
      (await db.select(db.transactions).get())
        ..sort((a, b) => a.dateCreated.compareTo(b.dateCreated));

  test('charge dates clamp to short months and return to the anchor day', () {
    var date = DateTime(2027, 1, 31);
    final dates = [
      for (var i = 0; i < 3; i++) date = nextCharge(date, 'monthly', 31)
    ];
    expect(dates,
        [DateTime(2027, 2, 28), DateTime(2027, 3, 31), DateTime(2027, 4, 30)]);
    expect(
        nextCharge(DateTime(2027, 12, 5), 'monthly', 5), DateTime(2028, 1, 5));
    expect(
        nextCharge(DateTime(2028, 2, 29), 'yearly', 29), DateTime(2029, 2, 28));
    expect(nextCharge(DateTime(2027, 12, 29, 12, 30), 'weekly', 29),
        DateTime(2028, 1, 5, 12, 30));
  });

  test('missed charges are all recorded and only one stays pending', () async {
    final start = DateTime(2027, 1, 10);
    await db.saveSubscription(sub(start), now: DateTime(2027, 1, 1));
    expect((await rows()).single.dateCreated, start);
    final now = DateTime(2027, 3, 15);
    await db.syncSubscriptions(now: now);
    await db.syncSubscriptions(now: now); // running twice adds nothing
    expect((await rows()).map((r) => r.dateCreated), [
      start,
      DateTime(2027, 2, 10),
      DateTime(2027, 3, 10),
      DateTime(2027, 4, 10)
    ]);
    expect((await rows()).every((r) => r.icon == 'tv'), isTrue);
  });

  test('edits and deletion touch the pending charge, never history', () async {
    await db.saveSubscription(sub(DateTime(2027, 1, 10)),
        now: DateTime(2027, 1, 20));
    final id = (await db.select(db.subscriptions).get()).single.id;
    final now = DateTime(2027, 1, 20);
    await db.saveSubscription(
        SubscriptionsCompanion(
            id: Value(id),
            amount: const Value(20),
            nextDate: Value(DateTime(2027, 2, 12)),
            anchorDay: const Value(12)),
        now: now);
    expect((await rows()).map((r) => (r.amount, r.dateCreated)),
        [(15.0, DateTime(2027, 1, 10)), (20.0, DateTime(2027, 2, 12))]);
    // A skipped charge is not recreated by an unrelated edit.
    await db.deleteTransaction((await rows()).last.id);
    await db.saveSubscription(
        SubscriptionsCompanion(id: Value(id), amount: const Value(30)),
        now: now);
    expect((await rows()).length, 1);
    await db.syncSubscriptions(now: DateTime(2027, 2, 13));
    expect((await rows()).last.dateCreated, DateTime(2027, 3, 12));
    await db.deleteSubscription(id, now: DateTime(2027, 2, 13));
    expect((await rows()).single.amount, 15);
    expect((await rows()).single.subscriptionId, isNull);
  });

  test('future payments are committed, not spent, until their date', () async {
    final now = DateTime.now();
    Future<void> add(double amount, Duration offset) =>
        db.into(db.transactions).insert(TransactionsCompanion.insert(
            name: '', amount: amount, dateCreated: Value(now.add(offset))));
    await add(10, const Duration(hours: -1));
    await add(15, const Duration(days: 10));
    await add(99, const Duration(days: 60));
    final start = now.subtract(const Duration(days: 1));
    final until = now.add(const Duration(days: 30));
    expect(await db.totalSpendAfterDay(start).first, 10);
    expect(await db.totalCommitted(until).first, 15);
    expect((await db.watchAllTransactions().first).single.amount, 10);
    final upcoming = await db.watchUpcoming().first;
    expect(upcoming.map((r) => r.amount), [15, 99]);
    // Moving it to the past with the date editor makes it count at once.
    await db.updateTransactionDate(upcoming.first.id, now);
    expect(await db.totalSpendAfterDay(start).first, 25);
  });

  testWidgets('editor saves category, icon and pending payment',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SubscriptionEditor()));
    await tester.tap(find.text('Guardar'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Guardar'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Escribe un nombre.'), -200,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byType(TextField).at(0), 'Spotify');
    await tester.enterText(find.byType(TextField).at(1), '9,99');
    await tester.tap(find.byTooltip('music'));
    await tester.scrollUntilVisible(find.text('Guardar'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.runAsync(() async {
      await tester.tap(find.text('Guardar'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    final saved =
        (await tester.runAsync(() => db.select(db.subscriptions).get()))!
            .single;
    expect((saved.name, saved.amount, saved.icon), ('Spotify', 9.99, 'music'));
    // Due today: charged now, next month pending.
    expect((await tester.runAsync(rows))!.length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('subscription list and upcoming page render on a small phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final next = DateTime.now().add(const Duration(days: 3));
    await tester.runAsync(() => db.saveSubscription(
        sub(DateTime(next.year, next.month, next.day), amount: 123456.78)));
    for (final (page, text) in [
      (const SubscriptionsPage(), 'Streaming'),
      (const UpcomingPage(), 'Netflix')
    ]) {
      await tester.pumpWidget(MaterialApp(home: page));
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(text), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  });
}
