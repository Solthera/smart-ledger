import 'package:drift/drift.dart';

import '../database/app_database.dart';

class BillReminderRepository {
  final AppDatabase db;

  BillReminderRepository(this.db);

  Future<int> add({
    required String title,
    required int amount,
    required DateTime dueDate,
    String billType = 'utilitas',
    int? tenorMonths,
    String frequency = 'monthly',
    int? sourceNotificationId,
  }) {
    final normalizedTenor =
        (tenorMonths != null && tenorMonths > 0) ? tenorMonths : null;
    return db
        .into(db.billReminders)
        .insert(
          BillRemindersCompanion.insert(
            title: title.trim(),
            billType: Value(billType),
            amount: amount,
            tenorMonths: Value(normalizedTenor),
            dueDate: dueDate,
            frequency: Value(frequency),
            sourceNotificationId: Value(sourceNotificationId),
          ),
        );
  }

  Future<void> update(
    int id, {
    String? title,
    String? billType,
    int? amount,
    int? tenorMonths,
    bool clearTenor = false,
    DateTime? dueDate,
    String? frequency,
  }) {
    return (db.update(db.billReminders)..where((b) => b.id.equals(id))).write(
      BillRemindersCompanion(
        title: title == null ? const Value.absent() : Value(title.trim()),
        billType: billType == null ? const Value.absent() : Value(billType),
        amount: amount == null ? const Value.absent() : Value(amount),
        tenorMonths: clearTenor
            ? const Value(null)
            : tenorMonths == null
            ? const Value.absent()
            : Value(tenorMonths > 0 ? tenorMonths : null),
        dueDate: dueDate == null ? const Value.absent() : Value(dueDate),
        frequency:
            frequency == null ? const Value.absent() : Value(frequency),
      ),
    );
  }

  Future<void> markPaid(int id) async {
    final existing = await (db.select(
      db.billReminders,
    )..where((b) => b.id.equals(id))).getSingleOrNull();
    if (existing == null) return;

    final tenor = existing.tenorMonths;
    if (tenor != null && tenor > 1) {
      final nextPaid = existing.paidMonths + 1;
      final completed = nextPaid >= tenor;
      final nextDue = DateTime(
        existing.dueDate.year,
        existing.dueDate.month + 1,
        existing.dueDate.day,
      );
      await (db.update(db.billReminders)..where((b) => b.id.equals(id))).write(
        BillRemindersCompanion(
          paidMonths: Value(nextPaid),
          isPaid: Value(completed),
          dueDate: completed ? const Value.absent() : Value(nextDue),
        ),
      );
      return;
    }

    await (db.update(db.billReminders)..where((b) => b.id.equals(id))).write(
      const BillRemindersCompanion(isPaid: Value(true)),
    );
  }

  Future<void> deleteById(int id) {
    return (db.delete(db.billReminders)..where((b) => b.id.equals(id))).go();
  }

  Stream<List<BillReminder>> watchUnpaid() {
    return (db.select(db.billReminders)
          ..where((b) => b.isPaid.equals(false))
          ..orderBy([(b) => OrderingTerm.asc(b.dueDate)]))
        .watch();
  }
}
