import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TransactionRepository(db);
  });

  tearDown(() async => db.close());

  test('addManual stores a manual out transaction', () async {
    final id = await repo.addManual(amount: 45000, direction: 'out');
    final tx = await repo.findById(id);
    expect(tx, isNotNull);
    expect(tx!.amount, 45000);
    expect(tx.parserUsed, 'manual');
    expect(tx.isEdited, false);
  });

  test('update sets isEdited true and keeps source fields', () async {
    final id = await repo.addManual(
      amount: 10000,
      direction: 'out',
      sourceText: 'raw text',
      sourcePackage: 'com.bca',
    );
    await repo.update(id, amount: 12000);
    final tx = await repo.findById(id);
    expect(tx!.amount, 12000);
    expect(tx.isEdited, true);
    expect(tx.sourceText, 'raw text');
    expect(tx.sourcePackage, 'com.bca');
  });

  test('invalid edits preserve the previous transaction', () async {
    final id = await repo.addManual(amount: 1000, direction: 'in');
    expect(() => repo.update(id, amount: 0), throwsArgumentError);
    expect(() => repo.update(id, direction: 'abc'), throwsArgumentError);
    final stored = await repo.findById(id);
    expect(stored!.amount, 1000);
    expect(stored.isEdited, isFalse);
  });

  test('deleteById removes transaction', () async {
    final id = await repo.addManual(amount: 5000, direction: 'out');
    await repo.deleteById(id);
    expect(await repo.findById(id), isNull);
  });

  test('watchAll filters by date range', () async {
    await repo.addManual(
      amount: 1,
      direction: 'out',
      occurredAt: DateTime(2026, 12, 1),
    );
    await repo.addManual(
      amount: 2,
      direction: 'out',
      occurredAt: DateTime(2026, 12, 15),
    );
    final list = await repo
        .watchAll(from: DateTime(2026, 12, 10), to: DateTime(2026, 12, 31))
        .first;
    expect(list.map((t) => t.amount), [2]);
  });
}
