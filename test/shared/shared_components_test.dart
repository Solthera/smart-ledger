import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:catat_uang/core/theme/app_theme.dart';
import 'package:catat_uang/shared/app_bottom_nav.dart';
import 'package:catat_uang/shared/catat_uang_logo.dart';
import 'package:catat_uang/shared/sage_hero_scaffold.dart';

void main() {
  testWidgets('SageHeroScaffold renders hero and sheetBody', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const SageHeroScaffold(
          hero: Text('Hero Area'),
          sheetBody: Text('Sheet Body'),
        ),
      ),
    );
    expect(find.text('Hero Area'), findsOneWidget);
    expect(find.text('Sheet Body'), findsOneWidget);
  });

  testWidgets('AppBottomNav shows 4 tabs and center FAB', (tester) async {
    var tappedTab = -1;
    var tappedFab = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          bottomNavigationBar: AppBottomNav(
            currentIndex: 0,
            onTap: (i) => tappedTab = i,
            onFabTap: () => tappedFab = true,
          ),
        ),
      ),
    );
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_beranda')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_riwayat')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_inbox')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_tagihan')), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_tab_riwayat')));
    expect(tappedTab, 1);
    await tester.tap(find.byKey(const Key('bottom_nav_fab')));
    expect(tappedFab, isTrue);
  });

  testWidgets('CatatUangLogo renders CustomPaint', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: CatatUangLogo())),
      ),
    );
    expect(find.byType(CatatUangLogo), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
