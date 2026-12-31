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
    int? parsedAmount,
    Duration window = const Duration(minutes: 3),
  }) async {
    final from = receivedAt.subtract(window);
    final to = receivedAt.add(window);
    final rows = await (db.select(db.rawNotifications)
          ..where((t) => t.receivedAt.isBetweenValues(from, to)))
        .get();

    String norm(String s) =>
        s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final targetTitle = norm(title);
    final targetBody = norm(body);

    for (final row in rows) {
      if (row.packageName == packageName &&
          norm(row.title) == targetTitle &&
          norm(row.body) == targetBody) {
        return row;
      }
      if (parsedAmount != null && parsedAmount > 0) {
        final rowCombined = '${row.title} ${row.body}';
        final rowAmount = _extractQuickAmount(rowCombined);
        if (rowAmount == parsedAmount) {
          final sameApp = row.packageName == packageName;
          final involvesGmail = row.packageName == 'com.google.android.gm' ||
              packageName == 'com.google.android.gm';
          if (sameApp || involvesGmail) {
            return row;
          }
        }
      }
    }
    return null;
  }

  static int? _extractQuickAmount(String text) {
    final m = RegExp(
      r'(?:rp\.?|idr)\s*([0-9][0-9.,]*)',
      caseSensitive: false,
    ).firstMatch(text);
    if (m == null) return null;
    var raw = m.group(1)!;
    if (RegExp(r',[0-9]{2}$').hasMatch(raw)) {
      raw = raw.substring(0, raw.length - 3);
    } else if (RegExp(r'\.[0-9]{2}$').hasMatch(raw) && raw.contains(',')) {
      raw = raw.substring(0, raw.length - 3);
    }
    return int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), ''));
  }

  Future<void> updateStatus(int id, String status) {
    return (db.update(db.rawNotifications)..where((t) => t.id.equals(id)))
        .write(RawNotificationsCompanion(parseStatus: Value(status)));
  }
}
