import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/features/receipt/receipt_confirm_screen.dart';
import 'package:catat_uang/features/receipt/receipt_scan_screen.dart';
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

  testWidgets('ReceiptScanScreen renders viewfinder, shutter, and privacy note', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const ReceiptScanScreen()),
    );
    await tester.pump();

    expect(find.text('Foto Struk'), findsOneWidget);
    expect(find.text('Arahkan kamera ke struk'), findsOneWidget);
    expect(find.byKey(const Key('receipt_shutter_button')), findsOneWidget);
    expect(
      find.text('Foto diproses di HP, tanpa dikirim ke mana pun.'),
      findsOneWidget,
    );
  });

  testWidgets('ReceiptConfirmScreen displays OCR result and saves with attachment', (
    tester,
  ) async {
    final cats = await db.select(db.categories).get();
    final belanja = cats.firstWhere((c) => c.name == 'Belanja');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: ReceiptConfirmScreen(
            attachmentPath: '/tmp/test_receipt.jpg',
            initialAmount: 87400,
            initialMerchant: 'Indomaret',
            initialDate: DateTime(2026, 12, 28, 12),
            initialCategoryId: belanja.id,
            confidence: 0.85,
            rawText: 'INDOMARET GRAND TOTAL 87.400',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Rp 87.400'), findsOneWidget);
    expect(find.text('Kepercayaan 85%'), findsOneWidget);
    expect(find.text('Indomaret'), findsOneWidget);
    expect(find.text('Belanja'), findsOneWidget);

    await tester.tap(find.byKey(const Key('receipt_save_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final txs = await db.select(db.transactions).get();
    expect(txs, hasLength(1));
    expect(txs.single.amount, 87400);
    expect(txs.single.merchant, 'Indomaret');
    expect(txs.single.parserUsed, 'ocr');
    expect(txs.single.attachmentPath, '/tmp/test_receipt.jpg');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
