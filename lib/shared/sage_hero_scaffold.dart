import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';

/// Full-bleed Sage gradient hero transitioning into a white rounded sheet.
class SageHeroScaffold extends StatelessWidget {
  final Widget hero;
  final Widget sheetBody;
  final Widget? bottomNavigationBar;
  final bool expandHero;

  const SageHeroScaffold({
    super.key,
    required this.hero,
    required this.sheetBody,
    this.bottomNavigationBar,
    this.expandHero = false,
  });

  @override
  Widget build(BuildContext context) {
    final sheet = Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        child: sheetBody,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.paper,
      bottomNavigationBar: bottomNavigationBar,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.sageDark, AppColors.sageLight],
          ),
        ),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: expandHero ? const SizedBox.shrink() : hero,
            ),
            if (expandHero) ...[
              Expanded(child: hero),
              sheet,
            ] else
              Expanded(child: sheet),
          ],
        ),
      ),
    );
  }
}
