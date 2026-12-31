import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/raw_notification_repository.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/services/category_rule_service.dart';
import 'package:catat_uang/services/notification_bridge.dart';
import 'package:catat_uang/services/notification_ingest.dart';

void main() {
  late AppDatabase db;
  late CategoryRuleService service;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.select(db.categories).get();
    service = CategoryRuleService(db);
  });

  tearDown(() async => db.close());

  test('matches known merchants to seeded categories and falls back to Lainnya', () async {
    final cats = await db.select(db.categories).get();
    final byName = {
      for (final c in cats.where((c) => c.type == 'out')) c.name: c.id,
    };

    expect(
      await service.matchCategoryId(merchant: 'Indomaret'),
      byName['Belanja'],
    );
    expect(
      await service.matchCategoryId(merchant: 'Kopi Kenangan'),
      byName['Makan & minum'],
    );
    expect(
      await service.matchCategoryId(merchant: 'Listrik PLN'),
      byName['Tagihan'],
    );
    expect(
      await service.matchCategoryId(merchant: 'Toko Misterius'),
      byName['Lainnya'],
    );
  });

  test('auto-ingest assigns category and manual override persists', () async {
    final rawRepo = RawNotificationRepository(db);
    final txRepo = TransactionRepository(db);
    final cats = await db.select(db.categories).get();
    final byName = {
      for (final c in cats.where((c) => c.type == 'out')) c.name: c.id,
    };

    await NotificationIngest.handle(
      rawRepo,
      RawNotificationEvent(
        packageName: 'com.bca',
        title: 'BCA mobile',
        text: 'Pembayaran QRIS Rp 87.400 di Indomaret berhasil',
        timestamp: DateTime(2026, 12, 29, 9, 0),
      ),
      txRepo: txRepo,
      categoryRules: service,
    );

    var txs = await txRepo.watchAll().first;
    expect(txs, hasLength(1));
    expect(txs.single.categoryId, byName['Belanja']);

    // Manual override survives and marks isEdited = true
    await txRepo.update(txs.single.id, categoryId: byName['Makan & minum']);
    final updated = await txRepo.findById(txs.single.id);
    expect(updated?.categoryId, byName['Makan & minum']);
    expect(updated?.isEdited, isTrue);
  });
}
