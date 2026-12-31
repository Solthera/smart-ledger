import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/features/manual_entry/manual_entry_screen.dart';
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

  testWidgets('ManualEntryScreen validates empty amount and saves valid tx', (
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

    // Empty amount: submit should not insert any row.
    await tester.tap(find.byKey(const Key('manual_submit_button')));
    await tester.pump();
    expect(await db.select(db.transactions).get(), isEmpty);

    // Valid amount + merchant: inserts transaction.
    await tester.enterText(
      find.byKey(const Key('manual_amount_input')),
      '45000',
    );
    await tester.enterText(
      find.byKey(const Key('manual_merchant_input')),
      'Kopi Kenangan',
    );
    await tester.pump();

    expect(find.text('Simpan pengeluaran · Rp 45.000'), findsOneWidget);
    await tester.tap(find.byKey(const Key('manual_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(1));
    expect(rows.single.amount, 45000);
    expect(rows.single.direction, 'out');
    expect(rows.single.merchant, 'Kopi Kenangan');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('ManualEntryScreen editId updates transaction with isEdited true', (
    tester,
  ) async {
    final repo = TransactionRepository(db);
    final id = await repo.addManual(
      amount: 45000,
      direction: 'out',
      merchant: 'Kopi Kenangan',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: ManualEntryScreen(editId: id),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.enterText(
      find.byKey(const Key('manual_amount_input')),
      '50000',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('manual_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final updated = await repo.findById(id);
    expect(updated?.amount, 50000);
    expect(updated?.isEdited, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
