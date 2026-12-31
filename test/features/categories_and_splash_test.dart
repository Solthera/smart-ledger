import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/category_repository.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/features/bills/bill_reminders_screen.dart';
import 'package:catat_uang/features/categories/manage_categories_screen.dart';
import 'package:catat_uang/features/splash/splash_screen.dart';
import 'package:catat_uang/providers.dart';
import 'package:catat_uang/services/category_rule_service.dart';
import 'package:catat_uang/shared/catat_uang_logo.dart';

void main() {
  late AppDatabase db;
  late CategoryRepository catRepo;
  late TransactionRepository txRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    catRepo = CategoryRepository(db);
    txRepo = TransactionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('seeded categories have locked Lainnya for each of the 3 types', () async {
    final all = await db.select(db.categories).get();
    expect(all.where((c) => c.type == 'out' && c.name == 'Lainnya' && c.isLocked), hasLength(1));
    expect(all.where((c) => c.type == 'in' && c.name == 'Lainnya' && c.isLocked), hasLength(1));
    expect(all.where((c) => c.type == 'bill' && c.name == 'Lainnya' && c.isLocked), hasLength(1));
  });

  test('CategoryRepository.add with keywords powers CategoryRuleService', () async {
    final id = await catRepo.add(
      name: 'Kopi & Kafe',
      type: 'out',
      icon: 'coffee',
      keywords: ['kopi kenangan', 'fore coffee'],
    );

    final kws = await catRepo.getKeywords(id);
    expect(kws, containsAll(['kopi kenangan', 'fore coffee']));

    final ruleService = CategoryRuleService(db);
    final matched = await ruleService.matchCategoryId(
      merchant: 'Kopi Kenangan Sudirman',
      sourceText: 'QRIS Kopi Kenangan Rp28.000',
    );
    expect(matched, id);
  });

  test('CategoryRepository.deleteSafe refuses locked Lainnya and reassigns custom tx', () async {
    final all = await db.select(db.categories).get();
    final lockedOut = all.firstWhere((c) => c.type == 'out' && c.isLocked);

    final lockedDeleted = await catRepo.deleteSafe(lockedOut.id);
    expect(lockedDeleted, isFalse);

    final customId = await catRepo.add(
      name: 'Gym & Fitness',
      type: 'out',
      icon: 'heart',
      keywords: ['celebrity fitness'],
    );
    final txId = await txRepo.addManual(
      amount: 350000,
      direction: 'out',
      categoryId: customId,
      occurredAt: DateTime(2026, 12, 20),
      merchant: 'Celebrity Fitness',
    );

    expect(await catRepo.countTransactions(customId), 1);
    final deleted = await catRepo.deleteSafe(customId);
    expect(deleted, isTrue);

    final updatedTx = await txRepo.findById(txId);
    expect(updatedTx?.categoryId, lockedOut.id);
    expect(await catRepo.getKeywords(customId), isEmpty);
  });

  testWidgets('ManageCategoriesScreen switches 3 tabs and opens P8 form sheet', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ManageCategoriesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kelola kategori'), findsOneWidget);
    expect(find.text('Makan & minum'), findsOneWidget);

    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(find.text('Gaji'), findsOneWidget);

    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();
    expect(find.text('Subscription'), findsOneWidget);

    await tester.tap(find.byKey(const Key('categories_add_top_button')));
    await tester.pumpAndSettle();
    expect(find.text('Tambah kategori'), findsOneWidget);
    expect(find.text('Simpan kategori'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('SplashScreen displays CatatUangLogo and app title', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const SplashScreen(),
      ),
    );
    await tester.pump();

    expect(find.byType(CatatUangLogo), findsOneWidget);
    expect(find.text('Catat Uang'), findsOneWidget);
  });

  testWidgets('P6 bill sheet uses Jenis tagihan dropdown and custom tenor', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const BillRemindersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bills_add_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('bill_type_dropdown')), findsOneWidget);
    await tester.tap(find.byKey(const Key('bill_type_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bill_type_opt_shopping')));
    await tester.pumpAndSettle();
    expect(find.text('Shopping'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('bill_amount_input')), '500000');
    await tester.pump();

    await tester.tap(find.byKey(const Key('bill_tenor_picker')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('tenor_option_custom')));
    await tester.tap(find.byKey(const Key('tenor_option_custom')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('custom_tenor_input')), '9');
    await tester.tap(find.byKey(const Key('custom_tenor_apply')));
    await tester.pumpAndSettle();

    expect(find.text('9 bulan'), findsOneWidget);
    expect(find.text('Rp 4.500.000'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
