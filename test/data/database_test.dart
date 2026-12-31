import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/database/seed.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('insert transaction and read back', () async {
    final id = await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: 45000,
            direction: 'out',
            occurredAt: DateTime(2026, 12, 28, 8, 12),
          ),
        );
    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(1));
    expect(rows.first.id, id);
    expect(rows.first.amount, 45000);
    expect(rows.first.direction, 'out');
    expect(rows.first.parserUsed, 'manual');
    expect(rows.first.isEdited, false);
  });

  test('transaction must reference an existing category', () async {
    final insert = db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: 5000,
            direction: 'out',
            occurredAt: DateTime(2026, 12, 29),
            categoryId: const Value(999),
          ),
        );
    await expectLater(insert, throwsA(isA<SqliteException>()));
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test('seed default categories inserts 16 unique across 3 types and is idempotent', () async {
    final initial = await db.select(db.categories).get();
    expect(initial, hasLength(16));
    expect(initial.where((c) => c.type == 'out'), hasLength(6));
    expect(initial.where((c) => c.type == 'in'), hasLength(5));
    expect(initial.where((c) => c.type == 'bill'), hasLength(5));
    final belanja = initial.firstWhere((c) => c.name == 'Belanja');
    await (db.delete(
      db.categoryRules,
    )..where((r) => r.categoryId.equals(belanja.id))).go();
    await (db.delete(
      db.categories,
    )..where((row) => row.name.equals('Belanja'))).go();
    await seedDefaultCategories(db);
    await seedDefaultCategories(db);
    final cats = await db.select(db.categories).get();
    expect(cats, hasLength(16));
    expect(
      cats.where((c) => c.type == 'out').map((c) => c.name),
      containsAll([
        'Makan & minum',
        'Belanja',
        'Transportasi',
        'Hiburan',
        'Tagihan',
        'Lainnya',
      ]),
    );
  });

  test(
    'insert raw notification with parseStatus default needs_review',
    () async {
      await db
          .into(db.rawNotifications)
          .insert(
            RawNotificationsCompanion.insert(
              packageName: 'com.bca',
              title: const Value('BCA mobile'),
              body: const Value('Transaksi Rp45.000 berhasil'),
              receivedAt: DateTime(2026, 12, 28, 8, 12),
            ),
          );
      final rows = await db.select(db.rawNotifications).get();
      expect(rows.single.parseStatus, 'needs_review');
    },
  );
}
