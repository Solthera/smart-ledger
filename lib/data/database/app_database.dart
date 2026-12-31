import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';
import 'seed.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Categories,
    Wallets,
    Transactions,
    CategoryRules,
    ParserRules,
    RawNotifications,
    Settings,
    BillReminders,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await seedDefaultCategories(this);
      await seedDefaultWallets(this);
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(transactions, transactions.attachmentPath);
      }
      if (from < 3) {
        await migrator.createTable(billReminders);
      }
      if (from < 4) {
        await migrator.createTable(wallets);
        await migrator.addColumn(transactions, transactions.walletId);
        await migrator.addColumn(billReminders, billReminders.billType);
        await migrator.addColumn(billReminders, billReminders.tenorMonths);
        await migrator.addColumn(billReminders, billReminders.paidMonths);
        await seedDefaultWallets(this);
      }
      if (from < 5) {
        await migrator.addColumn(categories, categories.type);
        await migrator.addColumn(categories, categories.isLocked);
        await (update(categories)..where((c) => c.name.equals('Lainnya')))
            .write(const CategoriesCompanion(isLocked: Value(true)));
        await seedDefaultCategories(this);
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'catat_uang');
  }
}
