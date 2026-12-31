import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/bill_reminder_repository.dart';
import 'package:catat_uang/data/repositories/raw_notification_repository.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/services/anomaly_detector.dart';
import 'package:catat_uang/services/notification_bridge.dart';
import 'package:catat_uang/services/notification_ingest.dart';

void main() {
  late AppDatabase db;
  late RawNotificationRepository rawRepo;
  late TransactionRepository txRepo;
  late BillReminderRepository billRepo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.select(db.categories).get();
    rawRepo = RawNotificationRepository(db);
    txRepo = TransactionRepository(db);
    billRepo = BillReminderRepository(db);
  });

  tearDown(() async => db.close());

  test('failed payment marks raw status failed without creating expense', () async {
    await NotificationIngest.handle(
      rawRepo,
      RawNotificationEvent(
        packageName: 'com.bca',
        title: 'BCA mobile',
        text: 'Pembayaran gagal Rp 152.000 ke Toko Bunga tidak berhasil',
        timestamp: DateTime(2026, 12, 29, 11, 2),
      ),
      txRepo: txRepo,
      billRepo: billRepo,
    );
    expect(await txRepo.watchAll().first, isEmpty);
    final special = await rawRepo.watchRefundAndFailed().first;
    expect(special.single.parseStatus, 'failed');
  });

  test('refund notification cancels matching outgoing transaction', () async {
    final ts = DateTime(2026, 12, 28, 10, 0);
    await txRepo.addManual(
      amount: 45000,
      direction: 'out',
      merchant: 'Kopi Kenangan',
      occurredAt: ts,
    );
    expect(await txRepo.watchAll().first, hasLength(1));

    await NotificationIngest.handle(
      rawRepo,
      RawNotificationEvent(
        packageName: 'com.gojek.gopay',
        title: 'GoPay',
        text: 'Dana kembali Refund Rp 45.000 untuk Kopi Kenangan',
        timestamp: ts.add(const Duration(hours: 4)),
      ),
      txRepo: txRepo,
      billRepo: billRepo,
    );
    expect(await txRepo.watchAll().first, isEmpty);
    final special = await rawRepo.watchRefundAndFailed().first;
    expect(special.single.parseStatus, 'refund');
  });

  test('bill due notification creates BillReminder', () async {
    await NotificationIngest.handle(
      rawRepo,
      RawNotificationEvent(
        packageName: 'com.bca',
        title: 'Tagihan Listrik PLN',
        text: 'Tagihan Rp 412.000 jatuh tempo segera',
        timestamp: DateTime(2026, 12, 29, 9, 0),
      ),
      txRepo: txRepo,
      billRepo: billRepo,
    );
    final bills = await billRepo.watchUnpaid().first;
    expect(bills, hasLength(1));
    expect(bills.single.amount, 412000);
  });

  test('AnomalyDetector triggers at >= 5 failed within 7 days and masks digits', () async {
    final now = DateTime(2026, 12, 29, 12, 0);
    for (var i = 0; i < 5; i++) {
      await rawRepo.insert(
        packageName: 'com.bca',
        title: 'BCA',
        body: 'Format baru rek 1234567890 gagal $i',
        receivedAt: now.subtract(Duration(days: i)),
      );
    }
    final allRaw = await rawRepo.watchAll().first;
    final anomalies = AnomalyDetector.detect(allRaw, now: now);
    expect(anomalies, hasLength(1));
    expect(anomalies.single.packageName, 'com.bca');
    expect(anomalies.single.failedCount, 5);
    expect(anomalies.single.sampleTexts.first, contains('****'));
    expect(anomalies.single.sampleTexts.first, isNot(contains('1234567890')));
  });
}
