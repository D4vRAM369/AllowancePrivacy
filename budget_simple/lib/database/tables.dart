import 'dart:convert';

import 'package:budget_simple/struct/categories.dart';
import 'package:budget_simple/struct/database_global.dart';
import 'package:budget_simple/struct/functions.dart';
import 'package:budget_simple/struct/translations.dart';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart' hide Column, Table;

export 'platform/shared.dart';
part 'tables.g.dart';

// Generate database code
// flutter packages pub run build_runner build --delete-conflicting-outputs

int schemaVersionGlobal = 2;

/// Keeps every voice note inside one encrypted backup file (BackupCrypto).
const maxVoiceBytes = 12 * 1024 * 1024;

class VoiceQuotaException implements Exception {}

class MapInColumnConverter extends TypeConverter<Map<String, String>, String> {
  const MapInColumnConverter();
  @override
  Map<String, String> fromSql(String fromDb) {
    return Map<String, String>.from(json.decode(fromDb));
  }

  @override
  String toSql(Map<String, String> value) {
    return json.encode(value);
  }
}

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get amount => real()();
  DateTimeColumn get dateCreated =>
      dateTime().clientDefault(() => DateTime.now())();
  TextColumn get category => text().nullable()();
  TextColumn get icon => text().nullable()();
  IntColumn get subscriptionId => integer().nullable()();

  /// Length of the attached voice note; null when there is none.
  IntColumn get voiceMs => integer().nullable()();
}

/// Audio sealed by Android Keystore (see VoiceBridge.kt), never plain. Kept out
/// of Transactions so listing movements does not load it.
class VoiceNotes extends Table {
  IntColumn get transactionId => integer()();
  BlobColumn get sealed => blob()();
  @override
  Set<Column> get primaryKey => {transactionId};
}

/// Each subscription keeps its next charge as a future row in Transactions.
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get amount => real()();
  TextColumn get category => text()();
  TextColumn get icon => text()();
  TextColumn get frequency => text()();
  DateTimeColumn get nextDate => dateTime()();
  IntColumn get anchorDay => integer()();
}

class SpendingLimit extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get amount => real()();
  DateTimeColumn get dateCreated =>
      dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get dateCreatedUntil =>
      dateTime().clientDefault(() => DateTime.now())();
}

@DriftDatabase(tables: [Transactions, SpendingLimit, VoiceNotes, Subscriptions])
class TransactionsDatabase extends _$TransactionsDatabase {
  TransactionsDatabase(QueryExecutor e) : super(e);

  @override
  int get schemaVersion => schemaVersionGlobal;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.addColumn(transactions, transactions.category);
            await migrator.addColumn(transactions, transactions.icon);
            await migrator.addColumn(transactions, transactions.subscriptionId);
            await migrator.addColumn(transactions, transactions.voiceMs);
            await migrator.createTable(voiceNotes);
            await migrator.createTable(subscriptions);
          }
        },
      );

  Future<int> createTransaction(TransactionsCompanion transaction) {
    return into(transactions).insert(transaction);
  }

  /// Update only the label so editing never recreates a financial movement.
  Future<int> updateTransactionName(int id, String name) async {
    if (name.length > 1000 || name.contains('\u0000')) {
      throw ArgumentError('Descripción no admitida.');
    }
    return (update(transactions)..where((row) => row.id.equals(id)))
        .write(TransactionsCompanion(name: Value(name)));
  }

  /// A future date turns the movement into an upcoming payment and back.
  Future<int> updateTransactionDate(int id, DateTime date) {
    if (date.year < 1900 || date.year > 9999) {
      throw ArgumentError('Fecha no admitida.');
    }
    return (update(transactions)..where((row) => row.id.equals(id)))
        .write(TransactionsCompanion(dateCreated: Value(date)));
  }

  /// Split read/write connections (platform/native.dart) miss updates made
  /// inside transactions, so open screens would keep stale data.
  void notifyChanged() => notifyUpdates({
        for (final table in allTables) TableUpdate.onTable(table),
      });

  Future<void> setVoiceNote(int id, Uint8List sealed, int ms) async {
    await transaction(() async {
      final used = await customSelect(
          'SELECT COALESCE(SUM(LENGTH(sealed)), 0) AS n FROM voice_notes '
          'WHERE transaction_id <> ?',
          variables: [Variable.withInt(id)]).getSingle();
      if (used.read<int>('n') + sealed.length > maxVoiceBytes) {
        throw VoiceQuotaException();
      }
      final changed = await (update(transactions)
            ..where((row) => row.id.equals(id)))
          .write(TransactionsCompanion(voiceMs: Value(ms)));
      if (changed == 0) throw StateError('El movimiento ya no existe.');
      await into(voiceNotes).insertOnConflictUpdate(
          VoiceNotesCompanion(transactionId: Value(id), sealed: Value(sealed)));
    });
    notifyChanged();
  }

  Future<Uint8List?> getVoiceNote(int id) async =>
      (await (select(voiceNotes)..where((row) => row.transactionId.equals(id)))
              .getSingleOrNull())
          ?.sealed;

  Future<void> deleteVoiceNote(int id) async {
    await transaction(() async {
      await (delete(voiceNotes)..where((row) => row.transactionId.equals(id)))
          .go();
      await (update(transactions)..where((row) => row.id.equals(id)))
          .write(const TransactionsCompanion(voiceMs: Value(null)));
    });
    notifyChanged();
  }

  Stream<List<Subscription>> watchSubscriptions() => (select(subscriptions)
        ..orderBy([(s) => OrderingTerm.asc(s.nextDate)]))
      .watch();

  TransactionsCompanion _charge(Subscription sub, DateTime date) =>
      TransactionsCompanion(
        name: Value(sub.name),
        amount: Value(sub.amount),
        category: Value(sub.category),
        icon: Value(sub.icon),
        subscriptionId: Value(sub.id),
        dateCreated: Value(date),
      );

  Expression<bool> _pendingOf($TransactionsTable row, int id, DateTime now) =>
      row.subscriptionId.equals(id) & row.dateCreated.isBiggerThanValue(now);

  /// Creates or edits a subscription. Only its pending charge follows an edit;
  /// charges already made are history. A charge the user deleted from
  /// "Próximos" stays skipped unless the date changes.
  Future<void> saveSubscription(SubscriptionsCompanion data,
      {DateTime? now}) async {
    final at = now ?? DateTime.now();
    await transaction(() async {
      if (!data.id.present) {
        final id = await into(subscriptions).insert(data);
        final sub = await (select(subscriptions)..where((s) => s.id.equals(id)))
            .getSingle();
        await into(transactions).insert(_charge(sub, sub.nextDate));
        return;
      }
      final id = data.id.value;
      final row = select(subscriptions)..where((s) => s.id.equals(id));
      final before = await row.getSingle();
      await (update(subscriptions)..where((s) => s.id.equals(id))).write(data);
      final after = await row.getSingle();
      final moved = before.nextDate != after.nextDate;
      final charge = _charge(after, after.nextDate);
      final updated = await (update(transactions)
            ..where((t) => _pendingOf(t, id, at)))
          .write(moved
              ? charge
              : charge.copyWith(dateCreated: const Value.absent()));
      if (updated == 0 && moved) await into(transactions).insert(charge);
    });
    await syncSubscriptions(now: at);
  }

  Future<void> deleteSubscription(int id, {DateTime? now}) async {
    final at = now ?? DateTime.now();
    await transaction(() async {
      final pending = await (select(transactions)
            ..where((t) => _pendingOf(t, id, at)))
          .get();
      for (final row in pending) {
        await deleteTransaction(row.id);
      }
      await (update(transactions)..where((t) => t.subscriptionId.equals(id)))
          .write(const TransactionsCompanion(subscriptionId: Value(null)));
      await (delete(subscriptions)..where((s) => s.id.equals(id))).go();
    });
    notifyChanged();
  }

  /// Schedules the following charge of every subscription whose date arrived,
  /// including all those missed while the app was closed.
  // ponytail: runs on launch and resume; a payment falling due while the app
  // stays open shows up on the next write or resume.
  Future<void> syncSubscriptions({DateTime? now}) async {
    final at = now ?? DateTime.now();
    await transaction(() async {
      final due = await (select(subscriptions)
            ..where((s) => s.nextDate.isSmallerOrEqualValue(at)))
          .get();
      for (final sub in due) {
        var next = sub.nextDate;
        while (!next.isAfter(at)) {
          next = nextCharge(next, sub.frequency, sub.anchorDay);
          await into(transactions).insert(_charge(sub, next));
        }
        await (update(subscriptions)..where((s) => s.id.equals(sub.id)))
            .write(SubscriptionsCompanion(nextDate: Value(next)));
      }
    });
    notifyChanged();
  }

  Stream<List<Transaction>> watchUpcoming() => (select(transactions)
        ..where((t) => t.dateCreated.isBiggerThan(currentDateAndTime))
        ..orderBy([(t) => OrderingTerm.asc(t.dateCreated)]))
      .watch();

  /// Payments still to come before the current allowance ends.
  Stream<double?> totalCommitted(DateTime until) {
    final total = transactions.amount.sum();
    final query = selectOnly(transactions)
      ..addColumns([total])
      ..where(transactions.dateCreated.isBiggerThan(currentDateAndTime) &
          transactions.dateCreated.isSmallerOrEqualValue(until));
    return query.map((row) => row.read(total)).watchSingleOrNull();
  }

  Future<Transaction> getTransaction(int id) {
    return (select(transactions)..where((tbl) => tbl.id.equals(id)))
        .getSingle();
  }

  Stream<List<Transaction>> watchAllTransactions(
      {int? limit, String? searchTerm}) {
    return (select(transactions)
          ..where((tbl) =>
              tbl.dateCreated.isSmallerOrEqual(currentDateAndTime) &
              (searchTerm == null
                  ? const Constant(true)
                  : tbl.name.lower().like("%${searchTerm.toLowerCase()}%")))
          ..orderBy([(t) => OrderingTerm.desc(t.dateCreated)])
          ..limit(limit ?? DEFAULT_LIMIT))
        .watch();
  }

  Stream<SpendingLimitData> watchSpendingLimit() {
    return (select(spendingLimit)..where((tbl) => tbl.id.equals(1)))
        .watchSingle();
  }

  Future<SpendingLimitData> getSpendingLimit() {
    return (select(spendingLimit)..where((tbl) => tbl.id.equals(1)))
        .getSingle();
  }

  Future<int> createOrUpdateSpendingLimit(SpendingLimitData spendingLimit) {
    if (spendingLimit.amount > MAX_AMOUNT) {
      spendingLimit = spendingLimit.copyWith(amount: MAX_AMOUNT - 1);
    }
    return into($SpendingLimitTable(attachedDatabase))
        .insertOnConflictUpdate(spendingLimit);
  }

  Stream<double?> totalSpendAfterDay(DateTime day) {
    final totalAmt = transactions.amount.sum();
    final JoinedSelectStatement<$TransactionsTable, Transaction> query;
    query = selectOnly(transactions)
      ..addColumns([totalAmt])
      ..where(transactions.dateCreated.isBiggerThanValue(day) &
          // Future payments only count once their date arrives.
          transactions.dateCreated.isSmallerOrEqual(currentDateAndTime));

    return query.map((row) => row.read(totalAmt)).watchSingleOrNull();
  }

  Future<int> deleteTransaction(id, {BuildContext? context}) async {
    if (context != null) {
      Transaction transaction = await getTransaction(id);
      final sealed = await getVoiceNote(id);
      if (!context.mounted) return 0;
      SnackBar snackBar = SnackBar(
        content: Text(
          '${translateText("Deleted")} ${formatAmount(transaction.amount)} ${translateText("transaction")}',
        ),
        action: SnackBarAction(
          label: translateText('Undo').capitalizeFirstofEach,
          onPressed: () async {
            await createTransaction(transaction.toCompanion(true));
            if (sealed != null) {
              await setVoiceNote(id, sealed, transaction.voiceMs ?? 0);
            }
          },
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }
    await (delete(voiceNotes)..where((note) => note.transactionId.equals(id)))
        .go();
    return (delete(transactions)
          ..where((transaction) => transaction.id.equals(id)))
        .go();
  }
}
