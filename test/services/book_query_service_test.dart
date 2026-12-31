import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/bill_reminder_repository.dart';
import 'package:catat_uang/data/repositories/transaction_repository.dart';
import 'package:catat_uang/features/ask_book/ask_book_screen.dart';
import 'package:catat_uang/providers.dart';
import 'package:catat_uang/services/book_query_service.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.select(db.wallets).get();
    await db.select(db.categories).get();
  });

  tearDown(() async {
    await db.close();
  });

  test('LocalBookQueryEngine answers spending, top expense, wallets, comparison, and bills', () async {
    final txRepo = TransactionRepository(db);
    final billRepo = BillReminderRepository(db);
    final now = DateTime(2026, 12, 20, 12, 0);

    await txRepo.addManual(
      amount: 5000000,
      direction: 'in',
      merchant: 'Gaji',
      occurredAt: DateTime(2026, 12, 1, 9, 0),
    );
    await txRepo.addManual(
      amount: 45000,
      direction: 'out',
      merchant: 'Kopi Kenangan',
      occurredAt: DateTime(2026, 12, 10, 10, 0),
    );
    await txRepo.addManual(
      amount: 250000,
      direction: 'out',
      merchant: 'Indomaret',
      occurredAt: DateTime(2026, 12, 15, 14, 0),
    );
    await txRepo.addManual(
      amount: 100000,
      direction: 'out',
      merchant: 'Makan Siang',
      occurredAt: DateTime(2026, 11, 15, 12, 0),
    );
    await billRepo.add(
      title: 'Listrik PLN',
      amount: 400000,
      dueDate: DateTime(2026, 12, 25),
    );

    final engine = LocalBookQueryEngine(db);

    final kopi = await engine.answer('bulan ini habis berapa buat kopi?', now: now);
    expect(kopi.headline, 'Rp 45.000');
    expect(kopi.items, hasLength(1));

    final top = await engine.answer('pengeluaran terbesar bulan ini', now: now);
    expect(top.headline, 'Rp 250.000');
    expect(top.items.first.title, 'Indomaret');

    final compare = await engine.answer('bandingin pengeluaran bulan lalu', now: now);
    expect(compare.summary, contains('naik'));

    final wallets = await engine.answer('saldo per dompet', now: now);
    expect(wallets.items, isNotEmpty);

    final bills = await engine.answer('tagihan aktif apa aja?', now: now);
    expect(bills.headline, contains('1 tagihan'));
    expect(bills.items.first.title, 'Listrik PLN');
  });

  testWidgets('AskBookScreen sends quick prompt and displays local answer', (tester) async {
    final txRepo = TransactionRepository(db);
    await txRepo.addManual(
      amount: 75000,
      direction: 'out',
      merchant: 'Kopi Tuku',
      occurredAt: DateTime.now(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.light(), home: const AskBookScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tanya Buku'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);

    await tester.tap(find.text('Pengeluaran terbesar'));
    await tester.pumpAndSettle();

    expect(find.text('Rp 75.000'), findsOneWidget);
    expect(find.text('Kopi Tuku'), findsOneWidget);
  });
}
