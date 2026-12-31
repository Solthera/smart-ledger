import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/features/history/history_screen.dart';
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

  testWidgets('HistoryScreen lists txs, opens DetailScreen and deletes via P5', (
    tester,
  ) async {
    final repo = TransactionRepository(db);
    await repo.addManual(amount: 100000, direction: 'in', merchant: 'Gaji');
    await repo.addManual(
      amount: 45000,
      direction: 'out',
      merchant: 'Kopi Kenangan',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HistoryScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Gaji'), findsOneWidget);
    expect(find.text('Kopi Kenangan'), findsOneWidget);

    // Search filter by merchant
    await tester.enterText(
      find.byKey(const Key('history_search_input')),
      'Kopi',
    );
    await tester.pump();
    expect(find.text('Kopi Kenangan'), findsOneWidget);
    expect(find.text('Gaji'), findsNothing);
    await tester.enterText(find.byKey(const Key('history_search_input')), '');
    await tester.pump();

    await tester.tap(find.text('Kopi Kenangan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Detail transaksi'), findsOneWidget);
    await tester.tap(find.text('Hapus transaksi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hapus transaksi ini?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final remaining = await db.select(db.transactions).get();
    expect(remaining, hasLength(1));
    expect(remaining.single.merchant, 'Gaji');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
