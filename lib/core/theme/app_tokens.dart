import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

class AppRadius {
  static const sheet = 28.0;
  static const dialog = 24.0;
  static const logoSquircle = 26.0;
  static const heroCard = 18.0;
  static const card = 16.0;
  static const chip = 14.0;
  static const input = 12.0;
  static const pill = 999.0;
}

class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

class AppTextStyles {
  static const heroAmount = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.68,
    height: 1.15,
  );

  static const screenTitle = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.22,
    height: 1.25,
    color: AppColors.ink,
  );

  static const sectionTitle = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const body = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.inkSecondary,
  );

  static const caption = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.inkMuted,
  );

  static const navLabel = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 10,
    fontWeight: FontWeight.w600,
  );
}
