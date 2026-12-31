import 'package:drift/drift.dart';

import '../database/app_database.dart';

class TransactionRepository {
  final AppDatabase db;
  TransactionRepository(this.db);

  void _validate(int? amount, String? direction) {
    if (amount != null && amount <= 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    if (direction != null && direction != 'in' && direction != 'out') {
      throw ArgumentError.value(direction, 'direction');
    }
  }

  Future<int> addManual({
    required int amount,
    required String direction,
    int? categoryId,
    int? walletId,
    DateTime? occurredAt,
    String? merchant,
    String? note,
    String? sourceText,
    String? sourcePackage,
    String? attachmentPath,
  }) {
    _validate(amount, direction);
    return db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: amount,
            direction: direction,
            categoryId: Value(categoryId),
            walletId: Value(walletId),
            occurredAt: occurredAt ?? DateTime.now(),
            merchant: Value(merchant),
            note: Value(note),
            sourceText: Value(sourceText),
            sourcePackage: Value(sourcePackage),
            attachmentPath: Value(attachmentPath),
            parserUsed: const Value('manual'),
          ),
        );
  }

  Future<int> addFromReceipt({
    required int amount,
    required String direction,
    required DateTime occurredAt,
    required String attachmentPath,
    String? merchant,
    int? categoryId,
    int? walletId,
    String? note,
    double? confidence,
    String? sourceText,
  }) {
    _validate(amount, direction);
    return db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: amount,
            direction: direction,
            categoryId: Value(categoryId),
            walletId: Value(walletId),
            occurredAt: occurredAt,
            merchant: Value(merchant),
            note: Value(note),
            attachmentPath: Value(attachmentPath),
            sourceText: Value(sourceText),
            parserUsed: const Value('ocr'),
            confidence: Value(confidence),
          ),
        );
  }

  Future<int> addFromNotification({
    required int amount,
    required String direction,
    required DateTime occurredAt,
    required String sourcePackage,
    required String sourceText,
    required int rawNotificationId,
    String parserUsed = 'regex',
    double? confidence,
    String? merchant,
    int? categoryId,
    int? walletId,
    String? note,
  }) {
    _validate(amount, direction);
    return db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amount: amount,
            direction: direction,
            categoryId: Value(categoryId),
            walletId: Value(walletId),
            occurredAt: occurredAt,
            merchant: Value(merchant),
            note: Value(note),
            sourcePackage: Value(sourcePackage),
            sourceText: Value(sourceText),
            rawNotificationId: Value(rawNotificationId),
            parserUsed: Value(parserUsed),
            confidence: Value(confidence),
          ),
        );
  }

  Future<List<Transaction>> findInWindow({
    required int amount,
    required String direction,
    required DateTime occurredAt,
    Duration window = const Duration(minutes: 5),
  }) {
    final start = occurredAt.subtract(window);
    final end = occurredAt.add(window);
    return (db.select(db.transactions)..where(
          (t) =>
              t.amount.equals(amount) &
              t.direction.equals(direction) &
              t.occurredAt.isBiggerOrEqualValue(start) &
              t.occurredAt.isSmallerOrEqualValue(end),
        ))
        .get();
  }

  Future<void> update(
    int id, {
    int? amount,
    String? direction,
    int? categoryId,
    int? walletId,
    DateTime? occurredAt,
    String? merchant,
    String? note,
  }) {
    _validate(amount, direction);
    return (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        amount: amount == null ? const Value.absent() : Value(amount),
        direction: direction == null ? const Value.absent() : Value(direction),
        categoryId: categoryId == null
            ? const Value.absent()
            : Value(categoryId),
        walletId: walletId == null ? const Value.absent() : Value(walletId),
        occurredAt: occurredAt == null
            ? const Value.absent()
            : Value(occurredAt),
        merchant: merchant == null ? const Value.absent() : Value(merchant),
        note: note == null ? const Value.absent() : Value(note),
        isEdited: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteById(int id) {
    return (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();
  }

  Future<Transaction?> findById(int id) {
    return (db.select(
      db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Stream<List<Transaction>> watchAll({DateTime? from, DateTime? to}) {
    final q = db.select(db.transactions)
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    if (from != null) q.where((t) => t.occurredAt.isBiggerOrEqualValue(from));
    if (to != null) q.where((t) => t.occurredAt.isSmallerThanValue(to));
    return q.watch();
  }
}
