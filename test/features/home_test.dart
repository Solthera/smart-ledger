import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/features/home/home_screen.dart';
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

  testWidgets('HomeScreen shows empty state 07 when no transactions', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Rp 0'), findsOneWidget);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
    expect(find.byKey(const Key('bottom_nav_fab')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('HomeScreen shows monthly summary and opens P1 quick sheet', (
    tester,
  ) async {
    final repo = TransactionRepository(db);
    await repo.addManual(amount: 100000, direction: 'in', merchant: 'Bonus');
    await repo.addManual(amount: 45000, direction: 'out', merchant: 'Kopi');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Saldo'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text('Rp 55.000'), findsNWidgets(2));
    expect(find.textContaining('Tren '), findsOneWidget);
    expect(find.text('Lihat semua'), findsOneWidget);

    // Open P3 Category Picker via Lihat semua
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat semua'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pilih kategori'), findsOneWidget);
    await tester.tap(find.text('Terapkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Switch back to Beranda and open P2 Month Picker
    await tester.tap(find.byKey(const Key('nav_tab_beranda')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('home_month_chip')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pilih periode'), findsOneWidget);
    await tester.tap(find.text('Terapkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const Key('bottom_nav_fab')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Tambah & Menu'), findsOneWidget);
    expect(find.text('Catat manual'), findsOneWidget);
    expect(find.text('Foto struk'), findsOneWidget);
    expect(find.text('Kalender spending'), findsOneWidget);
    expect(find.text('Pengingat tagihan'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
