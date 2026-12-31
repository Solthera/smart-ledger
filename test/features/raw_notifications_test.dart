import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/data/database/app_database.dart';
import 'package:catat_uang/data/repositories/raw_notification_repository.dart';
import 'package:catat_uang/features/raw_notifications/raw_notifications_screen.dart';
import 'package:catat_uang/features/settings/settings_screen.dart';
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

  testWidgets('RawNotificationsScreen shows empty state and seeded items', (
    tester,
  ) async {
    final repo = RawNotificationRepository(db);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const RawNotificationsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Belum ada notifikasi masuk'), findsOneWidget);

    await repo.insert(
      packageName: 'com.bca',
      title: 'BCA mobile',
      body: 'Transaksi Rp45.000 berhasil',
      receivedAt: DateTime(2026, 12, 29, 8, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('com.bca'), findsOneWidget);
    expect(find.text('BCA mobile'), findsOneWidget);
    expect(find.text('needs_review'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('SettingsScreen opens RawNotificationsScreen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Akses Notifikasi'), findsOneWidget);

    await tester.tap(find.text('Notifikasi mentah'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Data mentah, belum diproses'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
