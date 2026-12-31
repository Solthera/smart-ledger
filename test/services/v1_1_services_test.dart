import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/services/data_export_service.dart';
import 'package:catat_uang/services/wallet_mapper_service.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.select(db.wallets).get();
    await db.select(db.categories).get();
  });

  tearDown(() async => db.close());

  test('WalletMapperService maps packageName and Gmail text to matching wallet', () async {
    final mapper = WalletMapperService(db);
    final wallets = await db.select(db.wallets).get();
    final gopay = wallets.firstWhere((w) => w.name == 'GoPay');
    final livin = wallets.firstWhere((w) => w.name == "Livin' Mandiri");

    expect(
      await mapper.matchWalletId(packageName: 'com.gojek.gopay'),
      gopay.id,
    );
    expect(
      await mapper.matchWalletId(
        packageName: 'com.google.android.gm',
        title: "Livin' Mandiri",
        sourceText: 'Transfer berhasil Rp50.000',
      ),
      livin.id,
    );
  });

  test('DataExportService builds CSV, backs up & restores JSON, and resets safely', () async {
    final txRepo = TransactionRepository(db);
    final exporter = DataExportService(db);

    await txRepo.addManual(
      amount: 75000,
      direction: 'out',
      merchant: 'Kopi, Roti & Teh',
      note: 'Ngopi sore',
      occurredAt: DateTime(2026, 12, 30, 15, 0),
    );

    final csv = await exporter.buildTransactionsCsv();
    expect(csv, contains('Tanggal,Arah,Nominal,Kategori,Dompet,Merchant,Catatan,Sumber'));
    expect(csv, contains('"Kopi, Roti & Teh"'));
    expect(csv, contains('75000'));

    final backupJson = await exporter.buildBackupJson();
    await exporter.resetAllData();
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await db.select(db.wallets).get(), hasLength(4));

    final restoredCount = await exporter.restoreBackupJson(backupJson);
    expect(restoredCount, 1);
    final restored = await db.select(db.transactions).get();
    expect(restored, hasLength(1));
    expect(restored.single.merchant, 'Kopi, Roti & Teh');
  });
}
