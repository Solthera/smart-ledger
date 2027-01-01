import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_tokens.dart';

/// Floating frosted pill navbar (Opsi 1C) with solid sage active pill and separate right charcoal '+' FAB.
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onFabTap;
  final int inboxBadgeCount;
  final bool isFabActive;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onFabTap,
    this.inboxBadgeCount = 0,
    this.isFabActive = false,
  });

  void _handleTabTap(int index) {
    if (index != currentIndex) {
      HapticFeedback.selectionClick();
    }
    onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.paper,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.sage.withValues(alpha: 0.22),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.sageInk.withValues(alpha: 0.10),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _NavPillItem(
                        key: const Key('nav_tab_beranda'),
                        icon: AppIcons.house,
                        label: 'Beranda',
                        selected: currentIndex == 0,
                        onTap: () => _handleTabTap(0),
                      ),
                      _NavPillItem(
                        key: const Key('nav_tab_riwayat'),
                        icon: AppIcons.receiptText,
                        label: 'Riwayat',
                        selected: currentIndex == 1,
                        onTap: () => _handleTabTap(1),
                      ),
                      _NavPillItem(
                        key: const Key('nav_tab_inbox'),
                        icon: AppIcons.inbox,
                        label: 'Inbox',
                        selected: currentIndex == 2,
                        showDot: inboxBadgeCount > 0,
                        onTap: () => _handleTabTap(2),
                      ),
                      _NavPillItem(
                        key: const Key('nav_tab_tagihan'),
                        icon: AppIcons.bell,
                        label: 'Tagihan',
                        selected: currentIndex == 3,
                        onTap: () => _handleTabTap(3),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _AnimatedNavFab(onTap: onFabTap, isActive: isFabActive),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedNavFab extends StatefulWidget {
  final VoidCallback onTap;
  final bool isActive;

  const _AnimatedNavFab({required this.onTap, this.isActive = false});

  @override
  State<_AnimatedNavFab> createState() => _AnimatedNavFabState();
}

class _AnimatedNavFabState extends State<_AnimatedNavFab>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _tapPulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );
  late final Animation<double> _pulseScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.10)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.10, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 55,
    ),
  ]).animate(_tapPulse);

  @override
  void dispose() {
    _tapPulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tambah & Menu',
      child: ScaleTransition(
        scale: _pulseScale,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              key: const Key('bottom_nav_fab'),
              onTapDown: (_) => setState(() => _pressed = true),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: () {
                setState(() => _pressed = false);
                _tapPulse.forward(from: 0.0);
                HapticFeedback.lightImpact();
                widget.onTap();
              },
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: widget.isActive ? AppColors.sage : AppColors.charcoal,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.paper, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: (widget.isActive
                              ? AppColors.sage
                              : AppColors.charcoal)
                          .withValues(alpha: 0.26),
                      blurRadius: widget.isActive ? 20 : 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: AnimatedRotation(
                  turns: widget.isActive ? 0.25 : 0.0,
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutBack,
                  child: const SizedBox(
                    width: 22,
                    height: 22,
                    child: CustomPaint(painter: _QuickHubIconPainter()),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1AB-1 Refined icon: 3 soft squircles + proportional mini plus in bottom-right.
class _QuickHubIconPainter extends CustomPainter {
  const _QuickHubIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final paint = Paint()
      ..color = AppColors.paper
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final r = Radius.circular(2.3 * s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(3 * s, 3 * s, 7 * s, 7 * s), r),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(14 * s, 3 * s, 7 * s, 7 * s), r),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(3 * s, 14 * s, 7 * s, 7 * s), r),
      paint,
    );

    // Proportional mini plus (5x5 centered at 17.5, 17.5)
    canvas.drawLine(
      Offset(17.5 * s, 15 * s),
      Offset(17.5 * s, 20 * s),
      paint,
    );
    canvas.drawLine(
      Offset(15 * s, 17.5 * s),
      Offset(20 * s, 17.5 * s),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool showDot;
  final VoidCallback onTap;

  const _NavPillItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    this.showDot = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          splashColor: AppColors.sage.withValues(alpha: 0.14),
          highlightColor: AppColors.sage.withValues(alpha: 0.08),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: selected ? 1.0 : 0.0),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              final bg = Color.lerp(Colors.transparent, AppColors.sage, t)!;
              final fg = Color.lerp(
                AppColors.inkSecondary,
                AppColors.paper,
                t,
              )!;
              final horizontalPadding = lerpDouble(12, 14, t)!;
              final textOpacity = ((t - 0.18) / 0.82).clamp(0.0, 1.0);
              final dotOpacity = (1.0 - t).clamp(0.0, 1.0);

              return Container(
                height: 40,
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: t > 0.05
                      ? [
                          BoxShadow(
                            color: AppColors.sage.withValues(alpha: 0.28 * t),
                            blurRadius: 10 * t,
                            offset: Offset(0, 4 * t),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(icon, size: 18, color: fg),
                        if (showDot && dotOpacity > 0.05)
                          Positioned(
                            top: -2,
                            right: -3,
                            child: Opacity(
                              opacity: dotOpacity,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: AppColors.danger,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (t > 0.01)
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: t,
                          child: Opacity(
                            opacity: textOpacity,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Text(
                                label,
                                maxLines: 1,
                                softWrap: false,
                                style: AppTextStyles.navLabel.copyWith(
                                  color: AppColors.paper,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
