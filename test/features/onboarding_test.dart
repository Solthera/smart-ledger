import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/features/onboarding/onboarding_screen.dart';
import 'package:catat_uang/providers.dart';
import 'package:catat_uang/shared/catat_uang_logo.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.select(db.categories).get();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('onboarding shows logo, headline, CTA and skips to home', (
    tester,
  ) async {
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

    expect(find.byType(CatatUangLogo), findsOneWidget);
    expect(find.text('Catat transaksi otomatis dari notifikasi'), findsOneWidget);
    expect(find.text('Izinkan Akses Notifikasi'), findsOneWidget);
    expect(find.text('Lewati dulu'), findsOneWidget);

    await tester.tap(find.text('Lewati dulu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const Key('bottom_nav_fab')), findsOneWidget);
    final saved = await (db.select(
      db.settings,
    )..where((s) => s.key.equals('onboarding_done'))).getSingleOrNull();
    expect(saved?.value, 'true');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
