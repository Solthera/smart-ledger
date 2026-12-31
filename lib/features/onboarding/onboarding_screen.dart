import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../services/notification_bridge.dart';
import '../../shared/catat_uang_logo.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../home/home_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final NotificationBridge? bridge;

  const OnboardingScreen({super.key, this.bridge});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with WidgetsBindingObserver {
  late final NotificationBridge _bridge = widget.bridge ?? NotificationBridge();
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissionAndProceed();
    }
  }

  Future<void> _checkPermissionAndProceed() async {
    if (_navigating) return;
    try {
      final enabled = await _bridge.isNotificationAccessEnabled();
      if (enabled && mounted) {
        await _completeOnboarding();
      }
    } catch (_) {
      // Platform channel unavailable in widget tests.
    }
  }

  Future<void> _completeOnboarding() async {
    if (_navigating) return;
    _navigating = true;
    final db = ref.read(databaseProvider);
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          const SettingsCompanion(
            key: Value('onboarding_done'),
            value: Value('true'),
          ),
        );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
    );
  }

  Future<void> _openSettings() async {
    try {
      await _bridge.openNotificationAccessSettings();
    } catch (_) {
      // Ignore in widget tests without Android host.
    }
  }

  @override
  Widget build(BuildContext context) {
    return SageHeroScaffold(
      expandHero: true,
      hero: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CatatUangLogo(size: 96),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Catat Uang',
              style: AppTextStyles.sectionTitle.copyWith(
                color: AppColors.paper,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      sheetBody: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.xxl + 4,
          AppSpacing.xxl,
          AppSpacing.xxl,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Catat transaksi otomatis dari notifikasi',
                style: AppTextStyles.screenTitle,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Izinkan akses notifikasi bank dan e-wallet. Semua data tetap di HP ini.',
                style: AppTextStyles.body,
              ),
              const SizedBox(height: AppSpacing.xxl),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.charcoal,
                    foregroundColor: AppColors.paper,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    textStyle: AppTextStyles.sectionTitle.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: _openSettings,
                  child: const Text('Izinkan Akses Notifikasi'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 44,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.inkMuted,
                    textStyle: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: _completeOnboarding,
                  child: const Text('Lewati dulu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
