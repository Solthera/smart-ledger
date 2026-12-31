import 'package:drift/drift.dart';

import '../database/app_database.dart';

class RawNotificationRepository {
  final AppDatabase db;
  RawNotificationRepository(this.db);

  Future<int> insert({
    String? deliveryId,
    required String packageName,
    required String title,
    required String body,
    required DateTime receivedAt,
  }) {
    Future<int> insertRow() => db
        .into(db.rawNotifications)
        .insert(
          RawNotificationsCompanion.insert(
            packageName: packageName,
            title: Value(title),
            body: Value(body),
            receivedAt: receivedAt,
          ),
        );
    if (deliveryId == null) return insertRow();
    final key = 'notification_delivery/$deliveryId';
    return db.transaction(() async {
      final receipt = await (db.select(
        db.settings,
      )..where((row) => row.key.equals(key))).getSingleOrNull();
      if (receipt != null) return int.parse(receipt.value);
      final id = await insertRow();
      await db
          .into(db.settings)
          .insert(SettingsCompanion.insert(key: key, value: id.toString()));
      return id;
    });
  }

  Stream<List<RawNotification>> watchAll() {
    return (db.select(
      db.rawNotifications,
    )..orderBy([(t) => OrderingTerm.desc(t.receivedAt)])).watch();
  }

  Stream<List<RawNotification>> watchNeedsReview() {
    return (db.select(db.rawNotifications)
          ..where((t) => t.parseStatus.equals('needs_review'))
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)]))
        .watch();
  }

  Stream<List<RawNotification>> watchRefundAndFailed() {
    return (db.select(db.rawNotifications)
          ..where((t) => t.parseStatus.isIn(['failed', 'refund']))
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)]))
        .watch();
  }

  Future<RawNotification?> findRecentDuplicate({
    required String packageName,
    required String title,
    required String body,
    required DateTime receivedAt,
    Duration window = const Duration(minutes: 2),
  }) async {
    final from = receivedAt.subtract(window);
    final to = receivedAt.add(window);
    final rows = await (db.select(db.rawNotifications)
          ..where(
            (t) =>
                t.packageName.equals(packageName) &
                t.title.equals(title) &
                t.body.equals(body) &
                t.receivedAt.isBetweenValues(from, to),
          )
          ..limit(1))
        .get();
    return rows.firstOrNull;
  }

  Future<void> updateStatus(int id, String status) {
    return (db.update(db.rawNotifications)..where((t) => t.id.equals(id)))
        .write(RawNotificationsCompanion(parseStatus: Value(status)));
  }
}
