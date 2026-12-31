import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/raw_notification_repository.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/services/notification_bridge.dart';
import 'package:catat_uang/services/notification_ingest.dart';

void main() {
  late AppDatabase db;
  late RawNotificationRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = RawNotificationRepository(db);
  });
  tearDown(() async => db.close());

  test('handle saves event as raw notification', () async {
    final e = RawNotificationEvent(
      packageName: 'com.bca',
      title: 'BCA mobile',
      text: 'Transaksi Rp45.000',
      timestamp: DateTime(2026, 12, 28, 8, 12),
    );
    await NotificationIngest.handle(repo, e);
    final rows = await repo.watchAll().first;
    expect(rows, hasLength(1));
    expect(rows.single.packageName, 'com.bca');
    expect(rows.single.body, 'Transaksi Rp45.000');
    expect(rows.single.receivedAt, DateTime(2026, 12, 28, 8, 12));
    expect(rows.single.parseStatus, 'needs_review');
  });
  test(
    'replayed delivery is acknowledged after persistence without a duplicate',
    () async {
      final event = RawNotificationEvent(
        deliveryId: 'capture-1',
        packageName: 'com.bca',
        title: 'BCA mobile',
        text: 'Pembayaran Rp45.000',
        timestamp: DateTime(2026, 12, 29),
      );
      final acknowledgements = <String>[];
      final subscription = NotificationIngest.start(
        repo,
        Stream.fromIterable([event, event]),
        acknowledge: (id) async {
          expect(await repo.watchAll().first, hasLength(1));
          acknowledgements.add(id);
        },
      );
      await subscription.asFuture<void>();
      expect(acknowledgements, ['capture-1', 'capture-1']);
      expect(await repo.watchAll().first, hasLength(1));
    },
  );

  test('auto-ingest parses valid tx, skips noise, keeps needs_review, and deduplicates', () async {
    final txRepo = TransactionRepository(db);
    final ts = DateTime(2026, 12, 29, 9, 0);

    // 1. Valid transaction -> creates transaction + marks 'parsed'
    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        packageName: 'com.bca',
        title: 'BCA mobile',
        text: 'Transaksi Berhasil Rp45.000 ke KOPI KENANGAN via QRIS',
        timestamp: ts,
      ),
      txRepo: txRepo,
    );
    var txs = await txRepo.watchAll().first;
    expect(txs, hasLength(1));
    expect(txs.single.amount, 45000);
    expect(txs.single.parserUsed, 'regex');

    // 2. Duplicate within 5 minutes -> still only 1 transaction
    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        packageName: 'com.bca',
        title: 'BCA mobile',
        text: 'Transaksi Berhasil Rp45.000 ke Kopi Kenangan',
        timestamp: ts.add(const Duration(minutes: 1)),
      ),
      txRepo: txRepo,
    );
    expect(await txRepo.watchAll().first, hasLength(1));

    // 3. Noise (promo) -> 0 new transactions, status 'noise'
    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        packageName: 'com.gojek.gopay',
        title: 'GoPay',
        text: 'Promo diskon hingga Rp25.000 hari ini!',
        timestamp: ts.add(const Duration(minutes: 2)),
      ),
      txRepo: txRepo,
    );
    expect(await txRepo.watchAll().first, hasLength(1));
    final allRaw = await repo.watchAll().first;
    expect(allRaw.first.parseStatus, 'noise');

    // 4. Unparseable -> remains 'needs_review' in Inbox
    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        packageName: 'id.dana',
        title: 'DANA',
        text: 'Transaksi Anda selesai diproses',
        timestamp: ts.add(const Duration(minutes: 3)),
      ),
      txRepo: txRepo,
    );
    final needsReview = await repo.watchNeedsReview().first;
    expect(needsReview, hasLength(1));
    expect(needsReview.single.packageName, 'id.dana');
  });

  test('deduplicates identical Gmail notifications with different deliveryIds within 2 minutes', () async {
    final txRepo = TransactionRepository(db);
    final ts = DateTime(2026, 12, 29, 16, 25);

    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        deliveryId: 'gmail-1',
        packageName: 'com.google.android.gm',
        title: 'Bank Jago',
        text: 'Transfer ke GoPay Rp5.000',
        timestamp: ts,
      ),
      txRepo: txRepo,
    );
    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        deliveryId: 'gmail-2',
        packageName: 'com.google.android.gm',
        title: 'Bank Jago',
        text: 'Transfer ke GoPay Rp5.000',
        timestamp: ts.add(const Duration(seconds: 3)),
      ),
      txRepo: txRepo,
    );

    final allRaw = await repo.watchAll().first;
    expect(allRaw, hasLength(1));
  });

  test('deduplicates Bank Jago push + Gmail email for same QRIS amount within 3 minutes', () async {
    final txRepo = TransactionRepository(db);
    final ts = DateTime(2026, 12, 31, 13, 30);

    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        deliveryId: 'jago-push-1',
        packageName: 'com.jago.digitalBanking',
        title: 'Bank Jago',
        text: 'Pembayaran QRIS Rp 35.000 di Kopi Kenangan berhasil.',
        timestamp: ts,
      ),
      txRepo: txRepo,
    );
    await NotificationIngest.handle(
      repo,
      RawNotificationEvent(
        deliveryId: 'jago-gmail-1',
        packageName: 'com.google.android.gm',
        title: 'Bank Jago - Bukti Transaksi QRIS',
        text:
            'Pembayaran QRIS sebesar Rp35.000 di Kopi Kenangan. Terima kasih telah menggunakan Bank Jago.',
        timestamp: ts.add(const Duration(seconds: 12)),
      ),
      txRepo: txRepo,
    );

    final allRaw = await repo.watchAll().first;
    final allTx = await txRepo.watchAll().first;
    expect(allRaw, hasLength(1));
    expect(allTx, hasLength(1));
    expect(allTx.single.direction, 'out');
    expect(allTx.single.amount, 35000);
  });
}
