import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/bill_reminder_repository.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/data/repositories/wallet_repository.dart';
import 'package:catat_uang/features/analytics/category_detail_screen.dart';
import 'package:catat_uang/features/analytics/monthly_trend_detail_screen.dart';
import 'package:catat_uang/features/manual_entry/manual_entry_screen.dart';
import 'package:catat_uang/features/receipt/receipt_scan_screen.dart';
import 'package:catat_uang/parser/parse_result.dart';
import 'package:catat_uang/parser/parser_engine.dart';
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

  test('seeds 4 default wallets and allows adding a custom wallet', () async {
    final repo = WalletRepository(db);
    final initial = await repo.getAll();
    expect(
      initial.map((w) => w.name),
      containsAll(['Tunai (Cash)', "Livin' Mandiri", 'GoPay', 'wondr BNI']),
    );
    final defaultWallet = await repo.getDefault();
    expect(defaultWallet?.name, 'Tunai (Cash)');

    final newId = await repo.add('Bank Jago');
    final added = await repo.findById(newId);
    expect(added?.name, 'Bank Jago');
  });

  test('bill reminder tenor tracks installments until paid off', () async {
    final repo = BillReminderRepository(db);
    final id = await repo.add(
      title: 'Cicilan Belanja',
      billType: 'shopping',
      amount: 500000,
      tenorMonths: 3,
      dueDate: DateTime(2027, 1, 9),
    );

    var unpaid = await repo.watchUnpaid().first;
    expect(unpaid.single.billType, 'shopping');
    expect(unpaid.single.tenorMonths, 3);
    expect(unpaid.single.paidMonths, 0);

    await repo.markPaid(id);
    unpaid = await repo.watchUnpaid().first;
    expect(unpaid, hasLength(1));
    expect(unpaid.single.paidMonths, 1);

    await repo.markPaid(id);
    unpaid = await repo.watchUnpaid().first;
    expect(unpaid, hasLength(1));
    expect(unpaid.single.paidMonths, 2);

    await repo.markPaid(id);
    unpaid = await repo.watchUnpaid().first;
    expect(unpaid, isEmpty);
  });

  test('ParserEngine supports new m-banking apps and Gmail bank emails', () {
    expect(ParserEngine.appDisplayName('id.bni.wondr'), 'wondr by BNI');
    expect(ParserEngine.appDisplayName('com.jago.digitalBanking'), 'Bank Jago');
    expect(
      ParserEngine.appDisplayName('com.google.android.gm'),
      'Email Bank (Gmail)',
    );

    final res = ParserEngine.parse(
      RawNotificationInput(
        packageName: 'com.google.android.gm',
        title: "Livin' by Mandiri - Transfer Berhasil",
        body: 'Transfer ke WARUNG PADANG sebesar Rp 75.000 berhasil.',
        timestamp: DateTime(2026, 12, 29, 12, 0),
      ),
    );
    expect(res, isA<TransactionDraft>());
    final draft = res as TransactionDraft;
    expect(draft.amount, 75000);
    expect(draft.direction, 'out');
  });

  testWidgets('ManualEntryScreen toggles Pemasukan and selects wallet', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ManualEntryScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Nominal pengeluaran'), findsOneWidget);
    await tester.tap(find.byKey(const Key('manual_toggle_in')));
    await tester.pump();
    expect(find.text('Nominal pemasukan'), findsOneWidget);
    expect(find.text('Tunai (Cash)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('MonthlyTrendDetailScreen and CategoryDetailScreen render', (
    tester,
  ) async {
    final cats = await db.select(db.categories).get();
    final makan = cats.firstWhere((c) => c.name == 'Makan & minum');
    await TransactionRepository(db).addManual(
      amount: 95000,
      direction: 'out',
      merchant: 'Warung Padang',
      categoryId: makan.id,
      occurredAt: DateTime.now(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MonthlyTrendDetailScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Tren bulanan'), findsOneWidget);
    expect(find.text('Warung Padang'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: CategoryDetailScreen(category: makan),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Makan & minum'), findsOneWidget);
    expect(find.text('Daftar pengeluaran Makan & minum'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('ReceiptScanScreen places Galeri button beside shutter', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const ReceiptScanScreen()),
    );
    await tester.pump();
    expect(find.byKey(const Key('receipt_gallery_button')), findsOneWidget);
    expect(find.byKey(const Key('receipt_shutter_button')), findsOneWidget);
  });
}
