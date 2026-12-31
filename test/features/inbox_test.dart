import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/raw_notification_repository.dart';
import 'package:catat_uang/features/inbox/inbox_screen.dart';
import 'package:catat_uang/providers.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.select(db.categories).get();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('InboxScreen shows empty state, ignores item, and confirms via P7', (
    tester,
  ) async {
    final rawRepo = RawNotificationRepository(db);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.light(), home: const InboxScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Semua notifikasi sudah ditinjau'), findsOneWidget);

    // Seed 2 needs_review items
    await rawRepo.insert(
      packageName: 'com.bca',
      title: 'BCA mobile',
      body: 'Transaksi Berhasil Rp45.000 ke KOPI KENANGAN via QRIS',
      receivedAt: DateTime(2026, 12, 29, 9, 10),
    );
    await rawRepo.insert(
      packageName: 'com.gojek.gopay',
      title: 'GoPay',
      body: 'Pembayaran Rp18.500 di Warung Bu Sri berhasil',
      receivedAt: DateTime(2026, 12, 29, 9, 5),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('BCA mobile'), findsOneWidget);
    expect(find.text('GoPay'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Ignore first item (BCA mobile)
    await tester.tap(find.text('Abaikan').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('BCA mobile'), findsNothing);
    expect(find.text('GoPay'), findsOneWidget);
    expect(await db.select(db.transactions).get(), isEmpty);

    // Confirm remaining item (GoPay) via P7 sheet -> Simpan ke Riwayat
    await tester.tap(find.text('Konfirmasi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Konfirmasi transaksi'), findsOneWidget);
    await tester.tap(find.text('Simpan ke Riwayat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final txs = await db.select(db.transactions).get();
    expect(txs, hasLength(1));
    expect(txs.single.amount, 18500);
    expect(txs.single.merchant, 'Warung Bu Sri');
    expect(find.text('Semua notifikasi sudah ditinjau'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
