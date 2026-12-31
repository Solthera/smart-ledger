import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/features/onboarding/onboarding_screen.dart';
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

  testWidgets(
    'Fase 1 smoke flow: onboarding -> home -> manual -> history -> delete',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pump();

      // 1. Skip onboarding -> Beranda empty state
      await tester.tap(find.text('Lewati dulu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Rp 0'), findsOneWidget);

      // 2. Open FAB -> Catat manual
      await tester.tap(find.byKey(const Key('bottom_nav_fab')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Catat manual').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 3. Fill amount + merchant -> Save
      await tester.enterText(
        find.byKey(const Key('manual_amount_input')),
        '45000',
      );
      await tester.enterText(
        find.byKey(const Key('manual_merchant_input')),
        'Kopi Kenangan',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('manual_submit_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 4. Switch to Riwayat tab -> verify item -> open Detail -> delete via P5
      await tester.tap(find.byKey(const Key('nav_tab_riwayat')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Kopi Kenangan'), findsOneWidget);

      await tester.tap(find.text('Kopi Kenangan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Hapus transaksi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Belum ada transaksi'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
