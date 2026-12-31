import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/services/dedup_service.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository repo;
  late DedupService dedup;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = TransactionRepository(db);
    dedup = DedupService();
  });

  tearDown(() async => db.close());

  test('detects duplicate within 5 minute window with matching merchant', () async {
    final baseTime = DateTime(2026, 12, 29, 9, 0);
    final existingId = await repo.addManual(
      amount: 45000,
      direction: 'out',
      merchant: 'KOPI KENANGAN',
      occurredAt: baseTime,
    );

    final dup = await dedup.checkDuplicate(
      repo,
      amount: 45000,
      direction: 'out',
      occurredAt: baseTime.add(const Duration(minutes: 2)),
      merchant: 'Kopi Kenangan',
    );
    expect(dup.isDuplicate, isTrue);
    expect(dup.matchedTransactionId, existingId);
  });

  test('does not flag transactions outside 5 minute window or different merchant', () async {
    final baseTime = DateTime(2026, 12, 29, 9, 0);
    await repo.addManual(
      amount: 45000,
      direction: 'out',
      merchant: 'Kopi Kenangan',
      occurredAt: baseTime,
    );

    final later = await dedup.checkDuplicate(
      repo,
      amount: 45000,
      direction: 'out',
      occurredAt: baseTime.add(const Duration(minutes: 10)),
      merchant: 'Kopi Kenangan',
    );
    expect(later.isDuplicate, isFalse);

    final otherMerchant = await dedup.checkDuplicate(
      repo,
      amount: 45000,
      direction: 'out',
      occurredAt: baseTime.add(const Duration(minutes: 1)),
      merchant: 'Indomaret',
    );
    expect(otherMerchant.isDuplicate, isFalse);
  });
}
