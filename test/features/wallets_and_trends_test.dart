import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/data/repositories/wallet_repository.dart';
import 'package:catat_uang/features/analytics/monthly_trend_detail_screen.dart';
import 'package:catat_uang/features/home/home_screen.dart';
import 'package:catat_uang/features/wallets/manage_wallets_screen.dart';
import 'package:catat_uang/features/wallets/wallet_balance_detail_screen.dart';
import 'package:catat_uang/providers.dart';

void main() {
  late AppDatabase db;
  late WalletRepository walletRepo;
  late TransactionRepository txRepo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    walletRepo = WalletRepository(db);
    txRepo = TransactionRepository(db);
    await db.select(db.wallets).get();
  });

  tearDown(() async {
    await db.close();
  });

  test('WalletRepository blocks deleting wallet with non-zero balance and allows zero balance', () async {
    final wallets = await walletRepo.getAll();
    final gopay = wallets.firstWhere((w) => w.name == 'GoPay');

    await txRepo.addManual(
      amount: 500000,
      direction: 'in',
      walletId: gopay.id,
      occurredAt: DateTime(2026, 12, 20),
      merchant: 'Top up',
    );

    expect(await walletRepo.getBalance(gopay.id), 500000);
    expect(await walletRepo.deleteIfZeroBalance(gopay.id), isFalse);

    final emptyId = await walletRepo.add('Bank Jago');
    expect(await walletRepo.getBalance(emptyId), 0);
    expect(await walletRepo.deleteIfZeroBalance(emptyId), isTrue);
    expect(await walletRepo.findById(emptyId), isNull);
  });

  testWidgets('Home KPI badges Masuk/Keluar/Transaksi navigate to filtered History', (tester) async {
    final now = DateTime.now();
    await txRepo.addManual(
      amount: 1000000,
      direction: 'in',
      merchant: 'Gaji Bulanan',
      occurredAt: now,
    );
    await txRepo.addManual(
      amount: 50000,
      direction: 'out',
      merchant: 'Kopi Kenangan',
      occurredAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Masuk badge -> History shows only income
    await tester.tap(find.byKey(const Key('home_kpi_in')));
    await tester.pumpAndSettle();
    expect(find.text('Gaji Bulanan'), findsOneWidget);
    expect(find.text('Kopi Kenangan'), findsNothing);

    // Return to Beranda and tap Keluar badge -> History shows only expense
    await tester.tap(find.byKey(const Key('nav_tab_beranda')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_kpi_out')));
    await tester.pumpAndSettle();
    expect(find.text('Kopi Kenangan'), findsOneWidget);
    expect(find.text('Gaji Bulanan'), findsNothing);

    // Return to Beranda and tap Saldo block -> opens WalletBalanceDetailScreen
    await tester.tap(find.byKey(const Key('nav_tab_beranda')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_saldo_block')));
    await tester.pumpAndSettle();
    expect(find.byType(WalletBalanceDetailScreen), findsOneWidget);
    expect(find.text('Distribusi saldo per dompet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('MonthlyTrendDetailScreen toggles Pengeluaran and Pemasukan', (tester) async {
    final now = DateTime.now();
    await txRepo.addManual(
      amount: 3000000,
      direction: 'in',
      merchant: 'Gaji',
      occurredAt: now,
    );
    await txRepo.addManual(
      amount: 120000,
      direction: 'out',
      merchant: 'Belanja',
      occurredAt: now,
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
    await tester.pumpAndSettle();

    expect(find.text('Belanja'), findsOneWidget);
    expect(find.text('Gaji'), findsNothing);

    await tester.tap(find.byKey(const Key('trend_toggle_in')));
    await tester.pumpAndSettle();
    expect(find.text('Gaji'), findsOneWidget);
    expect(find.text('Belanja'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('ManageWalletsScreen disables delete for funded wallet', (tester) async {
    final wallets = await walletRepo.getAll();
    final livin = wallets.firstWhere((w) => w.name == "Livin' Mandiri");
    await txRepo.addManual(
      amount: 1200000,
      direction: 'in',
      walletId: livin.id,
      occurredAt: DateTime(2026, 12, 20),
      merchant: 'Gaji',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ManageWalletsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('wallet_row_${livin.id}')));
    await tester.pumpAndSettle();
    expect(find.textContaining('tidak dapat dihapus'), findsWidgets);
    final deleteBtn = tester.widget<TextButton>(
      find.byKey(const Key('wallet_form_delete_button')),
    );
    expect(deleteBtn.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
