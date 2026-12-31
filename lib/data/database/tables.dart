import 'package:drift/drift.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get type => text()
      .withLength(min: 1, max: 16)
      .withDefault(const Constant('out'))(); // out | in | bill
  TextColumn get icon => text().withLength(min: 1, max: 40)();
  BoolColumn get isDefault => boolean().withDefault(const Constant(true))();
  BoolColumn get isLocked => boolean().withDefault(const Constant(false))();
}

class Wallets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get initialBalance => integer().withDefault(const Constant(0))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get amount => integer()();
  TextColumn get direction =>
      text().withLength(min: 2, max: 3)(); // 'in' | 'out'
  TextColumn get merchant => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get categoryId =>
      integer().nullable().customConstraint('REFERENCES categories(id)')();
  IntColumn get walletId =>
      integer().nullable().customConstraint('REFERENCES wallets(id)')();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get sourcePackage => text().nullable()();
  TextColumn get sourceText => text().nullable()();
  IntColumn get rawNotificationId => integer().nullable().customConstraint(
    'REFERENCES raw_notifications(id)',
  )();
  TextColumn get parserUsed => text()
      .withLength(min: 1, max: 16)
      .withDefault(const Constant('manual'))(); // manual|regex|llm
  RealColumn get confidence => real().nullable()();
  TextColumn get attachmentPath => text().nullable()();
  BoolColumn get isEdited => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class CategoryRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get keyword => text().withLength(min: 1, max: 80)();
  IntColumn get categoryId =>
      integer().customConstraint('NOT NULL REFERENCES categories(id)')();
}

class ParserRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get packageName => text()();
  TextColumn get pattern => text()(); // JSON rule
  IntColumn get version => integer().withDefault(const Constant(1))();
}

class RawNotifications extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get packageName => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  DateTimeColumn get receivedAt => dateTime()();
  TextColumn get parseStatus => text()
      .withLength(min: 1, max: 16)
      .withDefault(
        const Constant('needs_review'),
      )(); // parsed|noise|needs_review|ignored
}

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class BillReminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 100)();
  TextColumn get billType => text()
      .withLength(min: 1, max: 30)
      .withDefault(const Constant('utilitas'))(); // subscription|shopping|utilitas|cicilan
  IntColumn get amount => integer()(); // nominal per bulan
  IntColumn get tenorMonths => integer().nullable()(); // mis. 3 bulan
  IntColumn get paidMonths => integer().withDefault(const Constant(0))();
  DateTimeColumn get dueDate => dateTime()();
  TextColumn get frequency => text()
      .withLength(min: 1, max: 20)
      .withDefault(const Constant('monthly'))();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  IntColumn get sourceNotificationId => integer().nullable().customConstraint(
    'REFERENCES raw_notifications(id)',
  )();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
