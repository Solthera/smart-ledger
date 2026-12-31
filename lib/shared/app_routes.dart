import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';

class AppRoutes {
  /// Fluid horizontal slide with subtle outgoing parallax matching FigCraft Prototype.
  static Future<T?> pushSlide<T>(BuildContext context, Widget page) {
    return Navigator.of(context).push<T>(
      PageRouteBuilder<T>(
        pageBuilder: (_, _, _) => page,
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          final enterCurve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutQuart,
            reverseCurve: Curves.easeInCubic,
          );
          final exitCurve = CurvedAnimation(
            parent: secondaryAnimation,
            curve: Curves.easeOutQuart,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.14, 0),
            ).animate(exitCurve),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(enterCurve),
              child: FadeTransition(
                opacity: Tween<double>(begin: 0.92, end: 1.0).animate(enterCurve),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Centered dissolve dialog matching P5 Prototype (260ms easeOutQuart, radius 24px).
Future<T?> showAppCenterDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup dialog',
    barrierColor: AppColors.overlayScrim,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (dialogContext, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Material(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(AppRadius.dialog),
            clipBehavior: Clip.antiAlias,
            child: builder(dialogContext),
          ),
        ),
      ),
    ),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}
