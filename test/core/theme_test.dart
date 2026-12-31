import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:catat_uang/core/theme/app_colors.dart';
import 'package:catat_uang/core/theme/app_icons.dart';
import 'package:catat_uang/core/theme/app_tokens.dart';

void main() {
  test('palette matches DESIGN.md v3', () {
    expect(AppColors.sage, const Color(0xFF5F7D56));
    expect(AppColors.charcoal, const Color(0xFF111827));
    expect(AppColors.paper, const Color(0xFFFFFFFF));
    expect(AppColors.soft, const Color(0xFFF5F6F8));
    expect(AppColors.line, const Color(0xFFE5E7EB));
    expect(AppColors.danger, const Color(0xFFC53939));
    expect(AppColors.warning, const Color(0xFFB45309));
    expect(AppColors.sageTint, const Color(0xFFEDF3EB));
  });

  test('radius scale matches DESIGN.md v3', () {
    expect(AppRadius.sheet, 28.0);
    expect(AppRadius.dialog, 24.0);
    expect(AppRadius.heroCard, 18.0);
    expect(AppRadius.card, 16.0);
    expect(AppRadius.chip, 14.0);
    expect(AppRadius.input, 12.0);
    expect(AppRadius.pill, 999.0);
  });

  test('AppIcons maps all 6 default category slugs to Lucide icons', () {
    expect(AppIcons.fromName('utensils'), LucideIcons.utensils);
    expect(AppIcons.fromName('shopping-bag'), LucideIcons.shoppingBag);
    expect(AppIcons.fromName('car'), LucideIcons.car);
    expect(AppIcons.fromName('clapperboard'), LucideIcons.clapperboard);
    expect(AppIcons.fromName('bell'), LucideIcons.bell);
    expect(AppIcons.fromName('layout-grid'), LucideIcons.layoutGrid);
    expect(AppIcons.fromName('unknown-slug'), LucideIcons.layoutGrid);
  });
}
