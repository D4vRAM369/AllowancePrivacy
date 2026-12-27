// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tables.dart';

// ignore_for_file: type=lint
class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, Transaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
      'amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _dateCreatedMeta =
      const VerificationMeta('dateCreated');
  @override
  late final GeneratedColumn<DateTime> dateCreated = GeneratedColumn<DateTime>(
      'date_created', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      clientDefault: () => DateTime.now());
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _subscriptionIdMeta =
      const VerificationMeta('subscriptionId');
  @override
  late final GeneratedColumn<int> subscriptionId = GeneratedColumn<int>(
      'subscription_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _voiceMsMeta =
      const VerificationMeta('voiceMs');
  @override
  late final GeneratedColumn<int> voiceMs = GeneratedColumn<int>(
      'voice_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, amount, dateCreated, category, icon, subscriptionId, voiceMs];
  @override
  String get aliasedName => _alias ?? 'transactions';
  @override
  String get actualTableName => 'transactions';
  @override
  VerificationContext validateIntegrity(Insertable<Transaction> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('date_created')) {
      context.handle(
          _dateCreatedMeta,
          dateCreated.isAcceptableOrUnknown(
              data['date_created']!, _dateCreatedMeta));
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    }
    if (data.containsKey('subscription_id')) {
      context.handle(
          _subscriptionIdMeta,
          subscriptionId.isAcceptableOrUnknown(
              data['subscription_id']!, _subscriptionIdMeta));
    }
    if (data.containsKey('voice_ms')) {
      context.handle(_voiceMsMeta,
          voiceMs.isAcceptableOrUnknown(data['voice_ms']!, _voiceMsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Transaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transaction(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      dateCreated: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}date_created'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category']),
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon']),
      subscriptionId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}subscription_id']),
      voiceMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}voice_ms']),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class Transaction extends DataClass implements Insertable<Transaction> {
  final int id;
  final String name;
  final double amount;
  final DateTime dateCreated;
  final String? category;
  final String? icon;
  final int? subscriptionId;

  /// Length of the attached voice note; null when there is none.
  final int? voiceMs;
  const Transaction(
      {required this.id,
      required this.name,
      required this.amount,
      required this.dateCreated,
      this.category,
      this.icon,
      this.subscriptionId,
      this.voiceMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['amount'] = Variable<double>(amount);
    map['date_created'] = Variable<DateTime>(dateCreated);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || subscriptionId != null) {
      map['subscription_id'] = Variable<int>(subscriptionId);
    }
    if (!nullToAbsent || voiceMs != null) {
      map['voice_ms'] = Variable<int>(voiceMs);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      name: Value(name),
      amount: Value(amount),
      dateCreated: Value(dateCreated),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      subscriptionId: subscriptionId == null && nullToAbsent
          ? const Value.absent()
          : Value(subscriptionId),
      voiceMs: voiceMs == null && nullToAbsent
          ? const Value.absent()
          : Value(voiceMs),
    );
  }

  factory Transaction.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transaction(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      amount: serializer.fromJson<double>(json['amount']),
      dateCreated: serializer.fromJson<DateTime>(json['dateCreated']),
      category: serializer.fromJson<String?>(json['category']),
      icon: serializer.fromJson<String?>(json['icon']),
      subscriptionId: serializer.fromJson<int?>(json['subscriptionId']),
      voiceMs: serializer.fromJson<int?>(json['voiceMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'amount': serializer.toJson<double>(amount),
      'dateCreated': serializer.toJson<DateTime>(dateCreated),
      'category': serializer.toJson<String?>(category),
      'icon': serializer.toJson<String?>(icon),
      'subscriptionId': serializer.toJson<int?>(subscriptionId),
      'voiceMs': serializer.toJson<int?>(voiceMs),
    };
  }

  Transaction copyWith(
          {int? id,
          String? name,
          double? amount,
          DateTime? dateCreated,
          Value<String?> category = const Value.absent(),
          Value<String?> icon = const Value.absent(),
          Value<int?> subscriptionId = const Value.absent(),
          Value<int?> voiceMs = const Value.absent()}) =>
      Transaction(
        id: id ?? this.id,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        dateCreated: dateCreated ?? this.dateCreated,
        category: category.present ? category.value : this.category,
        icon: icon.present ? icon.value : this.icon,
        subscriptionId:
            subscriptionId.present ? subscriptionId.value : this.subscriptionId,
        voiceMs: voiceMs.present ? voiceMs.value : this.voiceMs,
      );
  @override
  String toString() {
    return (StringBuffer('Transaction(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('dateCreated: $dateCreated, ')
          ..write('category: $category, ')
          ..write('icon: $icon, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('voiceMs: $voiceMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, name, amount, dateCreated, category, icon, subscriptionId, voiceMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transaction &&
          other.id == this.id &&
          other.name == this.name &&
          other.amount == this.amount &&
          other.dateCreated == this.dateCreated &&
          other.category == this.category &&
          other.icon == this.icon &&
          other.subscriptionId == this.subscriptionId &&
          other.voiceMs == this.voiceMs);
}

class TransactionsCompanion extends UpdateCompanion<Transaction> {
  final Value<int> id;
  final Value<String> name;
  final Value<double> amount;
  final Value<DateTime> dateCreated;
  final Value<String?> category;
  final Value<String?> icon;
  final Value<int?> subscriptionId;
  final Value<int?> voiceMs;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.amount = const Value.absent(),
    this.dateCreated = const Value.absent(),
    this.category = const Value.absent(),
    this.icon = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    this.voiceMs = const Value.absent(),
  });
  TransactionsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required double amount,
    this.dateCreated = const Value.absent(),
    this.category = const Value.absent(),
    this.icon = const Value.absent(),
    this.subscriptionId = const Value.absent(),
    this.voiceMs = const Value.absent(),
  })  : name = Value(name),
        amount = Value(amount);
  static Insertable<Transaction> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<double>? amount,
    Expression<DateTime>? dateCreated,
    Expression<String>? category,
    Expression<String>? icon,
    Expression<int>? subscriptionId,
    Expression<int>? voiceMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
      if (dateCreated != null) 'date_created': dateCreated,
      if (category != null) 'category': category,
      if (icon != null) 'icon': icon,
      if (subscriptionId != null) 'subscription_id': subscriptionId,
      if (voiceMs != null) 'voice_ms': voiceMs,
    });
  }

  TransactionsCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<double>? amount,
      Value<DateTime>? dateCreated,
      Value<String?>? category,
      Value<String?>? icon,
      Value<int?>? subscriptionId,
      Value<int?>? voiceMs}) {
    return TransactionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dateCreated: dateCreated ?? this.dateCreated,
      category: category ?? this.category,
      icon: icon ?? this.icon,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      voiceMs: voiceMs ?? this.voiceMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (dateCreated.present) {
      map['date_created'] = Variable<DateTime>(dateCreated.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (subscriptionId.present) {
      map['subscription_id'] = Variable<int>(subscriptionId.value);
    }
    if (voiceMs.present) {
      map['voice_ms'] = Variable<int>(voiceMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('dateCreated: $dateCreated, ')
          ..write('category: $category, ')
          ..write('icon: $icon, ')
          ..write('subscriptionId: $subscriptionId, ')
          ..write('voiceMs: $voiceMs')
          ..write(')'))
        .toString();
  }
}

class $SpendingLimitTable extends SpendingLimit
    with TableInfo<$SpendingLimitTable, SpendingLimitData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpendingLimitTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
      'amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _dateCreatedMeta =
      const VerificationMeta('dateCreated');
  @override
  late final GeneratedColumn<DateTime> dateCreated = GeneratedColumn<DateTime>(
      'date_created', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      clientDefault: () => DateTime.now());
  static const VerificationMeta _dateCreatedUntilMeta =
      const VerificationMeta('dateCreatedUntil');
  @override
  late final GeneratedColumn<DateTime> dateCreatedUntil =
      GeneratedColumn<DateTime>('date_created_until', aliasedName, false,
          type: DriftSqlType.dateTime,
          requiredDuringInsert: false,
          clientDefault: () => DateTime.now());
  @override
  List<GeneratedColumn> get $columns =>
      [id, amount, dateCreated, dateCreatedUntil];
  @override
  String get aliasedName => _alias ?? 'spending_limit';
  @override
  String get actualTableName => 'spending_limit';
  @override
  VerificationContext validateIntegrity(Insertable<SpendingLimitData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('date_created')) {
      context.handle(
          _dateCreatedMeta,
          dateCreated.isAcceptableOrUnknown(
              data['date_created']!, _dateCreatedMeta));
    }
    if (data.containsKey('date_created_until')) {
      context.handle(
          _dateCreatedUntilMeta,
          dateCreatedUntil.isAcceptableOrUnknown(
              data['date_created_until']!, _dateCreatedUntilMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpendingLimitData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpendingLimitData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      dateCreated: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}date_created'])!,
      dateCreatedUntil: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}date_created_until'])!,
    );
  }

  @override
  $SpendingLimitTable createAlias(String alias) {
    return $SpendingLimitTable(attachedDatabase, alias);
  }
}

class SpendingLimitData extends DataClass
    implements Insertable<SpendingLimitData> {
  final int id;
  final double amount;
  final DateTime dateCreated;
  final DateTime dateCreatedUntil;
  const SpendingLimitData(
      {required this.id,
      required this.amount,
      required this.dateCreated,
      required this.dateCreatedUntil});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['amount'] = Variable<double>(amount);
    map['date_created'] = Variable<DateTime>(dateCreated);
    map['date_created_until'] = Variable<DateTime>(dateCreatedUntil);
    return map;
  }

  SpendingLimitCompanion toCompanion(bool nullToAbsent) {
    return SpendingLimitCompanion(
      id: Value(id),
      amount: Value(amount),
      dateCreated: Value(dateCreated),
      dateCreatedUntil: Value(dateCreatedUntil),
    );
  }

  factory SpendingLimitData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpendingLimitData(
      id: serializer.fromJson<int>(json['id']),
      amount: serializer.fromJson<double>(json['amount']),
      dateCreated: serializer.fromJson<DateTime>(json['dateCreated']),
      dateCreatedUntil: serializer.fromJson<DateTime>(json['dateCreatedUntil']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'amount': serializer.toJson<double>(amount),
      'dateCreated': serializer.toJson<DateTime>(dateCreated),
      'dateCreatedUntil': serializer.toJson<DateTime>(dateCreatedUntil),
    };
  }

  SpendingLimitData copyWith(
          {int? id,
          double? amount,
          DateTime? dateCreated,
          DateTime? dateCreatedUntil}) =>
      SpendingLimitData(
        id: id ?? this.id,
        amount: amount ?? this.amount,
        dateCreated: dateCreated ?? this.dateCreated,
        dateCreatedUntil: dateCreatedUntil ?? this.dateCreatedUntil,
      );
  @override
  String toString() {
    return (StringBuffer('SpendingLimitData(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('dateCreated: $dateCreated, ')
          ..write('dateCreatedUntil: $dateCreatedUntil')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, amount, dateCreated, dateCreatedUntil);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpendingLimitData &&
          other.id == this.id &&
          other.amount == this.amount &&
          other.dateCreated == this.dateCreated &&
          other.dateCreatedUntil == this.dateCreatedUntil);
}

class SpendingLimitCompanion extends UpdateCompanion<SpendingLimitData> {
  final Value<int> id;
  final Value<double> amount;
  final Value<DateTime> dateCreated;
  final Value<DateTime> dateCreatedUntil;
  const SpendingLimitCompanion({
    this.id = const Value.absent(),
    this.amount = const Value.absent(),
    this.dateCreated = const Value.absent(),
    this.dateCreatedUntil = const Value.absent(),
  });
  SpendingLimitCompanion.insert({
    this.id = const Value.absent(),
    required double amount,
    this.dateCreated = const Value.absent(),
    this.dateCreatedUntil = const Value.absent(),
  }) : amount = Value(amount);
  static Insertable<SpendingLimitData> custom({
    Expression<int>? id,
    Expression<double>? amount,
    Expression<DateTime>? dateCreated,
    Expression<DateTime>? dateCreatedUntil,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amount != null) 'amount': amount,
      if (dateCreated != null) 'date_created': dateCreated,
      if (dateCreatedUntil != null) 'date_created_until': dateCreatedUntil,
    });
  }

  SpendingLimitCompanion copyWith(
      {Value<int>? id,
      Value<double>? amount,
      Value<DateTime>? dateCreated,
      Value<DateTime>? dateCreatedUntil}) {
    return SpendingLimitCompanion(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      dateCreated: dateCreated ?? this.dateCreated,
      dateCreatedUntil: dateCreatedUntil ?? this.dateCreatedUntil,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (dateCreated.present) {
      map['date_created'] = Variable<DateTime>(dateCreated.value);
    }
    if (dateCreatedUntil.present) {
      map['date_created_until'] = Variable<DateTime>(dateCreatedUntil.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpendingLimitCompanion(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('dateCreated: $dateCreated, ')
          ..write('dateCreatedUntil: $dateCreatedUntil')
          ..write(')'))
        .toString();
  }
}

class $VoiceNotesTable extends VoiceNotes
    with TableInfo<$VoiceNotesTable, VoiceNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VoiceNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _transactionIdMeta =
      const VerificationMeta('transactionId');
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
      'transaction_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _sealedMeta = const VerificationMeta('sealed');
  @override
  late final GeneratedColumn<Uint8List> sealed = GeneratedColumn<Uint8List>(
      'sealed', aliasedName, false,
      type: DriftSqlType.blob, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [transactionId, sealed];
  @override
  String get aliasedName => _alias ?? 'voice_notes';
  @override
  String get actualTableName => 'voice_notes';
  @override
  VerificationContext validateIntegrity(Insertable<VoiceNote> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('transaction_id')) {
      context.handle(
          _transactionIdMeta,
          transactionId.isAcceptableOrUnknown(
              data['transaction_id']!, _transactionIdMeta));
    }
    if (data.containsKey('sealed')) {
      context.handle(_sealedMeta,
          sealed.isAcceptableOrUnknown(data['sealed']!, _sealedMeta));
    } else if (isInserting) {
      context.missing(_sealedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {transactionId};
  @override
  VoiceNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VoiceNote(
      transactionId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}transaction_id'])!,
      sealed: attachedDatabase.typeMapping
          .read(DriftSqlType.blob, data['${effectivePrefix}sealed'])!,
    );
  }

  @override
  $VoiceNotesTable createAlias(String alias) {
    return $VoiceNotesTable(attachedDatabase, alias);
  }
}

class VoiceNote extends DataClass implements Insertable<VoiceNote> {
  final int transactionId;
  final Uint8List sealed;
  const VoiceNote({required this.transactionId, required this.sealed});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['transaction_id'] = Variable<int>(transactionId);
    map['sealed'] = Variable<Uint8List>(sealed);
    return map;
  }

  VoiceNotesCompanion toCompanion(bool nullToAbsent) {
    return VoiceNotesCompanion(
      transactionId: Value(transactionId),
      sealed: Value(sealed),
    );
  }

  factory VoiceNote.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VoiceNote(
      transactionId: serializer.fromJson<int>(json['transactionId']),
      sealed: serializer.fromJson<Uint8List>(json['sealed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'transactionId': serializer.toJson<int>(transactionId),
      'sealed': serializer.toJson<Uint8List>(sealed),
    };
  }

  VoiceNote copyWith({int? transactionId, Uint8List? sealed}) => VoiceNote(
        transactionId: transactionId ?? this.transactionId,
        sealed: sealed ?? this.sealed,
      );
  @override
  String toString() {
    return (StringBuffer('VoiceNote(')
          ..write('transactionId: $transactionId, ')
          ..write('sealed: $sealed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(transactionId, $driftBlobEquality.hash(sealed));
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VoiceNote &&
          other.transactionId == this.transactionId &&
          $driftBlobEquality.equals(other.sealed, this.sealed));
}

class VoiceNotesCompanion extends UpdateCompanion<VoiceNote> {
  final Value<int> transactionId;
  final Value<Uint8List> sealed;
  const VoiceNotesCompanion({
    this.transactionId = const Value.absent(),
    this.sealed = const Value.absent(),
  });
  VoiceNotesCompanion.insert({
    this.transactionId = const Value.absent(),
    required Uint8List sealed,
  }) : sealed = Value(sealed);
  static Insertable<VoiceNote> custom({
    Expression<int>? transactionId,
    Expression<Uint8List>? sealed,
  }) {
    return RawValuesInsertable({
      if (transactionId != null) 'transaction_id': transactionId,
      if (sealed != null) 'sealed': sealed,
    });
  }

  VoiceNotesCompanion copyWith(
      {Value<int>? transactionId, Value<Uint8List>? sealed}) {
    return VoiceNotesCompanion(
      transactionId: transactionId ?? this.transactionId,
      sealed: sealed ?? this.sealed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (sealed.present) {
      map['sealed'] = Variable<Uint8List>(sealed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VoiceNotesCompanion(')
          ..write('transactionId: $transactionId, ')
          ..write('sealed: $sealed')
          ..write(')'))
        .toString();
  }
}

class $SubscriptionsTable extends Subscriptions
    with TableInfo<$SubscriptionsTable, Subscription> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubscriptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
      'amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
      'icon', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _frequencyMeta =
      const VerificationMeta('frequency');
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
      'frequency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nextDateMeta =
      const VerificationMeta('nextDate');
  @override
  late final GeneratedColumn<DateTime> nextDate = GeneratedColumn<DateTime>(
      'next_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _anchorDayMeta =
      const VerificationMeta('anchorDay');
  @override
  late final GeneratedColumn<int> anchorDay = GeneratedColumn<int>(
      'anchor_day', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, amount, category, icon, frequency, nextDate, anchorDay];
  @override
  String get aliasedName => _alias ?? 'subscriptions';
  @override
  String get actualTableName => 'subscriptions';
  @override
  VerificationContext validateIntegrity(Insertable<Subscription> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
          _iconMeta, icon.isAcceptableOrUnknown(data['icon']!, _iconMeta));
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(_frequencyMeta,
          frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta));
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('next_date')) {
      context.handle(_nextDateMeta,
          nextDate.isAcceptableOrUnknown(data['next_date']!, _nextDateMeta));
    } else if (isInserting) {
      context.missing(_nextDateMeta);
    }
    if (data.containsKey('anchor_day')) {
      context.handle(_anchorDayMeta,
          anchorDay.isAcceptableOrUnknown(data['anchor_day']!, _anchorDayMeta));
    } else if (isInserting) {
      context.missing(_anchorDayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Subscription map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Subscription(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      icon: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon'])!,
      frequency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}frequency'])!,
      nextDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}next_date'])!,
      anchorDay: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}anchor_day'])!,
    );
  }

  @override
  $SubscriptionsTable createAlias(String alias) {
    return $SubscriptionsTable(attachedDatabase, alias);
  }
}

class Subscription extends DataClass implements Insertable<Subscription> {
  final int id;
  final String name;
  final double amount;
  final String category;
  final String icon;
  final String frequency;
  final DateTime nextDate;
  final int anchorDay;
  const Subscription(
      {required this.id,
      required this.name,
      required this.amount,
      required this.category,
      required this.icon,
      required this.frequency,
      required this.nextDate,
      required this.anchorDay});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['amount'] = Variable<double>(amount);
    map['category'] = Variable<String>(category);
    map['icon'] = Variable<String>(icon);
    map['frequency'] = Variable<String>(frequency);
    map['next_date'] = Variable<DateTime>(nextDate);
    map['anchor_day'] = Variable<int>(anchorDay);
    return map;
  }

  SubscriptionsCompanion toCompanion(bool nullToAbsent) {
    return SubscriptionsCompanion(
      id: Value(id),
      name: Value(name),
      amount: Value(amount),
      category: Value(category),
      icon: Value(icon),
      frequency: Value(frequency),
      nextDate: Value(nextDate),
      anchorDay: Value(anchorDay),
    );
  }

  factory Subscription.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Subscription(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      amount: serializer.fromJson<double>(json['amount']),
      category: serializer.fromJson<String>(json['category']),
      icon: serializer.fromJson<String>(json['icon']),
      frequency: serializer.fromJson<String>(json['frequency']),
      nextDate: serializer.fromJson<DateTime>(json['nextDate']),
      anchorDay: serializer.fromJson<int>(json['anchorDay']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'amount': serializer.toJson<double>(amount),
      'category': serializer.toJson<String>(category),
      'icon': serializer.toJson<String>(icon),
      'frequency': serializer.toJson<String>(frequency),
      'nextDate': serializer.toJson<DateTime>(nextDate),
      'anchorDay': serializer.toJson<int>(anchorDay),
    };
  }

  Subscription copyWith(
          {int? id,
          String? name,
          double? amount,
          String? category,
          String? icon,
          String? frequency,
          DateTime? nextDate,
          int? anchorDay}) =>
      Subscription(
        id: id ?? this.id,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        icon: icon ?? this.icon,
        frequency: frequency ?? this.frequency,
        nextDate: nextDate ?? this.nextDate,
        anchorDay: anchorDay ?? this.anchorDay,
      );
  @override
  String toString() {
    return (StringBuffer('Subscription(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('category: $category, ')
          ..write('icon: $icon, ')
          ..write('frequency: $frequency, ')
          ..write('nextDate: $nextDate, ')
          ..write('anchorDay: $anchorDay')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, name, amount, category, icon, frequency, nextDate, anchorDay);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Subscription &&
          other.id == this.id &&
          other.name == this.name &&
          other.amount == this.amount &&
          other.category == this.category &&
          other.icon == this.icon &&
          other.frequency == this.frequency &&
          other.nextDate == this.nextDate &&
          other.anchorDay == this.anchorDay);
}

class SubscriptionsCompanion extends UpdateCompanion<Subscription> {
  final Value<int> id;
  final Value<String> name;
  final Value<double> amount;
  final Value<String> category;
  final Value<String> icon;
  final Value<String> frequency;
  final Value<DateTime> nextDate;
  final Value<int> anchorDay;
  const SubscriptionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.amount = const Value.absent(),
    this.category = const Value.absent(),
    this.icon = const Value.absent(),
    this.frequency = const Value.absent(),
    this.nextDate = const Value.absent(),
    this.anchorDay = const Value.absent(),
  });
  SubscriptionsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required double amount,
    required String category,
    required String icon,
    required String frequency,
    required DateTime nextDate,
    required int anchorDay,
  })  : name = Value(name),
        amount = Value(amount),
        category = Value(category),
        icon = Value(icon),
        frequency = Value(frequency),
        nextDate = Value(nextDate),
        anchorDay = Value(anchorDay);
  static Insertable<Subscription> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<double>? amount,
    Expression<String>? category,
    Expression<String>? icon,
    Expression<String>? frequency,
    Expression<DateTime>? nextDate,
    Expression<int>? anchorDay,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
      if (category != null) 'category': category,
      if (icon != null) 'icon': icon,
      if (frequency != null) 'frequency': frequency,
      if (nextDate != null) 'next_date': nextDate,
      if (anchorDay != null) 'anchor_day': anchorDay,
    });
  }

  SubscriptionsCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<double>? amount,
      Value<String>? category,
      Value<String>? icon,
      Value<String>? frequency,
      Value<DateTime>? nextDate,
      Value<int>? anchorDay}) {
    return SubscriptionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      icon: icon ?? this.icon,
      frequency: frequency ?? this.frequency,
      nextDate: nextDate ?? this.nextDate,
      anchorDay: anchorDay ?? this.anchorDay,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (nextDate.present) {
      map['next_date'] = Variable<DateTime>(nextDate.value);
    }
    if (anchorDay.present) {
      map['anchor_day'] = Variable<int>(anchorDay.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('category: $category, ')
          ..write('icon: $icon, ')
          ..write('frequency: $frequency, ')
          ..write('nextDate: $nextDate, ')
          ..write('anchorDay: $anchorDay')
          ..write(')'))
        .toString();
  }
}

abstract class _$TransactionsDatabase extends GeneratedDatabase {
  _$TransactionsDatabase(QueryExecutor e) : super(e);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $SpendingLimitTable spendingLimit = $SpendingLimitTable(this);
  late final $VoiceNotesTable voiceNotes = $VoiceNotesTable(this);
  late final $SubscriptionsTable subscriptions = $SubscriptionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [transactions, spendingLimit, voiceNotes, subscriptions];
}
