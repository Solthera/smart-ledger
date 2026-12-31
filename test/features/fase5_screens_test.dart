import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/raw_notification_repository.dart';
import 'package:catat_uang/features/bills/bill_reminders_screen.dart';
import 'package:catat_uang/features/calendar/spending_calendar_screen.dart';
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

  testWidgets('SpendingCalendarScreen renders streak and legend', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SpendingCalendarScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Kalender'), findsOneWidget);
    expect(find.text('tanpa pengeluaran berturut-turut'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(find.text('Tanpa pengeluaran'), findsOneWidget);
    expect(find.text('Ada pengeluaran'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('BillRemindersScreen adds bill via P6 and marks paid', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const BillRemindersScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Belum ada pengingat tagihan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bills_add_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.enterText(
      find.byKey(const Key('bill_title_input')),
      'Listrik PLN',
    );
    await tester.enterText(
      find.byKey(const Key('bill_amount_input')),
      '412000',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('bill_save_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Listrik PLN'), findsOneWidget);
    expect(find.text('Rp 412.000'), findsNWidgets(2));

    await tester.tap(find.text('Tandai lunas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Belum ada pengingat tagihan'), findsOneWidget);
    final txs = await db.select(db.transactions).get();
    expect(txs, hasLength(1));
    expect(txs.single.amount, 412000);
    expect(txs.single.merchant, 'Listrik PLN');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('InboxScreen shows anomaly banner 13 when >=5 failed in 7 days', (
    tester,
  ) async {
    final rawRepo = RawNotificationRepository(db);
    final now = DateTime.now();
    for (var i = 0; i < 5; i++) {
      await rawRepo.insert(
        packageName: 'com.bca',
        title: 'BCA mobile',
        body: 'Format tidak dikenal $i',
        receivedAt: now.subtract(Duration(hours: i)),
      );
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.light(), home: const InboxScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.text('Notifikasi BCA mobile mungkin berubah formatnya'),
      findsOneWidget,
    );
    expect(find.text('Kirim contoh teks'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
