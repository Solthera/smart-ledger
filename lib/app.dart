import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/receipt/receipt_processing_screen.dart';
import 'features/splash/splash_screen.dart';
import 'providers.dart';
import 'services/notification_bridge.dart';
import 'services/notification_ingest.dart';

class CatatUangApp extends ConsumerStatefulWidget {
  final Duration minSplashDuration;

  const CatatUangApp({
    super.key,
    this.minSplashDuration = const Duration(milliseconds: 1450),
  });

  @override
  ConsumerState<CatatUangApp> createState() => _CatatUangAppState();
}

class _CatatUangAppState extends ConsumerState<CatatUangApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final NotificationBridge _bridge = NotificationBridge();
  StreamSubscription<void>? _ingestSub;
  StreamSubscription<String>? _sharedImageSub;
  late final Future<bool> _shouldShowOnboarding = _checkOnboarding();

  @override
  void initState() {
    super.initState();
    try {
      _ingestSub = NotificationIngest.start(
        ref.read(rawNotificationRepositoryProvider),
        _bridge.events,
        txRepo: ref.read(transactionRepositoryProvider),
        dedup: ref.read(dedupServiceProvider),
        categoryRules: ref.read(categoryRuleServiceProvider),
        walletMapper: ref.read(walletMapperServiceProvider),
        billRepo: ref.read(billReminderRepositoryProvider),
        acknowledge: _bridge.acknowledge,
      );
      _sharedImageSub = _bridge.sharedImages.listen(_handleSharedImage);
      _checkInitialSharedImage();
    } catch (_) {
      // Channels unavailable in headless widget tests.
    }
  }

  Future<void> _checkInitialSharedImage() async {
    try {
      final path = await _bridge.consumeInitialSharedImage();
      if (path != null && path.isNotEmpty) {
        _handleSharedImage(path);
      }
    } catch (_) {}
  }

  void _handleSharedImage(String imagePath) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => ReceiptProcessingScreen(imagePath: imagePath),
        ),
      );
    });
  }

  @override
  void dispose() {
    _ingestSub?.cancel();
    _sharedImageSub?.cancel();
    super.dispose();
  }

  Future<bool> _checkOnboarding() async {
    final minDelay = widget.minSplashDuration > Duration.zero
        ? Future<void>.delayed(widget.minSplashDuration)
        : Future<void>.value();
    final db = ref.read(databaseProvider);
    final row = await (db.select(
      db.settings,
    )..where((s) => s.key.equals('onboarding_done'))).getSingleOrNull();
    bool showOnboarding;
    if (row?.value == 'true') {
      showOnboarding = false;
    } else {
      try {
        final enabled = await _bridge.isNotificationAccessEnabled();
        showOnboarding = !enabled;
      } catch (_) {
        showOnboarding = true;
      }
    }
    await minDelay;
    return showOnboarding;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'Catat Uang',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: FutureBuilder<bool>(
        future: _shouldShowOnboarding,
        builder: (context, snap) {
          final Widget child;
          if (!snap.hasData) {
            child = const SplashScreen(key: ValueKey('splash'));
          } else {
            child = snap.data!
                ? const OnboardingScreen(key: ValueKey('onboarding'))
                : const HomeScreen(key: ValueKey('home'));
          }
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.985, end: 1.0).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: child,
                ),
              );
            },
            child: child,
          );
        },
      ),
    );
  }
}
