import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../providers.dart';
import '../../shared/app_routes.dart';
import '../../shared/formatters.dart';
import '../../shared/sage_hero_scaffold.dart';
import 'manage_wallets_screen.dart';

const _slicePalette = <Color>[
  AppColors.sage,
  AppColors.sageInk,
  AppColors.sageLight,
  AppColors.charcoal,
  AppColors.inkSecondary,
  AppColors.sageDark,
];

class WalletBalanceDetailScreen extends ConsumerWidget {
  const WalletBalanceDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final balances = WalletRepository.computeBalances(wallets, allTx);

    final totalBalance = balances.values.fold<int>(0, (s, v) => s + v);
    final sortedWallets = List.of(wallets)
      ..sort((a, b) => (balances[b.id] ?? 0).compareTo(balances[a.id] ?? 0));

    final positiveTotal = sortedWallets.fold<int>(0, (sum, w) {
      final b = balances[w.id] ?? 0;
      return b > 0 ? sum + b : sum;
    });

    final slices = <_PieSlice>[];
    for (var i = 0; i < sortedWallets.length; i++) {
      final w = sortedWallets[i];
      final bal = balances[w.id] ?? 0;
      if (bal > 0 && positiveTotal > 0) {
        slices.add(
          _PieSlice(
            label: w.name,
            amount: bal,
            fraction: bal / positiveTotal,
            color: _slicePalette[i % _slicePalette.length],
          ),
        );
      }
    }

    return SageHeroScaffold(
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.paper,
                    minimumSize: const Size(64, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.chevronLeft, size: 16),
                      SizedBox(width: 4),
                      Text('Kembali'),
                    ],
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Detail saldo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                InkWell(
                  key: const Key('wallet_detail_manage_button'),
                  onTap: () => AppRoutes.pushSlide(
                    context,
                    const ManageWalletsScreen(),
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.paper.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      'Kelola',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.paper,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Total saldo semua dompet',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              formatRupiah(totalBalance),
              style: AppTextStyles.heroAmount.copyWith(
                color: AppColors.paper,
                fontSize: 32,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Distribusi dari ${wallets.length} dompet aktif',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.88),
              ),
            ),
          ],
        ),
      ),
      sheetBody: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.heroCard),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Distribusi saldo per dompet',
                  style: AppTextStyles.sectionTitle,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (slices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Text(
                      'Belum ada saldo positif untuk ditampilkan pada grafik.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body,
                    ),
                  )
                else
                  Row(
                    children: [
                      SizedBox(
                        width: 132,
                        height: 132,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 650),
                              curve: Curves.easeOutCubic,
                              builder: (_, progress, _) => CustomPaint(
                                size: const Size(124, 124),
                                painter: _DonutChartPainter(
                                  slices: slices,
                                  progress: progress,
                                ),
                              ),
                            ),
                            Text(
                              '${wallets.length} dompet',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          children: [
                            for (var i = 0; i < slices.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: slices[i].color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      slices[i].label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.caption.copyWith(
                                        color: AppColors.ink,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${(slices[i].fraction * 100).round()}%',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.inkMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text('Rincian per dompet', style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppSpacing.md),
          Container(
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                for (var i = 0; i < sortedWallets.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.line),
                  Builder(
                    builder: (_) {
                      final wallet = sortedWallets[i];
                      final bal = balances[wallet.id] ?? 0;
                      final pct = (bal > 0 && positiveTotal > 0)
                          ? ((bal / positiveTotal) * 100).round()
                          : 0;
                      final color = _slicePalette[i % _slicePalette.length];
                      return InkWell(
                        onTap: () => AppRoutes.pushSlide(
                          context,
                          const ManageWalletsScreen(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: bal > 0 ? color : AppColors.line,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      wallet.name,
                                      style: AppTextStyles.sectionTitle
                                          .copyWith(fontSize: 14),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      bal > 0
                                          ? '$pct% dari total saldo'
                                          : 'Saldo kosong',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                formatRupiah(bal),
                                style: AppTextStyles.sectionTitle.copyWith(
                                  fontSize: 14,
                                  color: bal < 0
                                      ? AppColors.danger
                                      : AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PieSlice {
  final String label;
  final int amount;
  final double fraction;
  final Color color;

  const _PieSlice({
    required this.label,
    required this.amount,
    required this.fraction,
    required this.color,
  });
}

class _DonutChartPainter extends CustomPainter {
  final List<_PieSlice> slices;
  final double progress;

  _DonutChartPainter({required this.slices, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 12;
    const strokeWidth = 22.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    var startAngle = -math.pi / 2;
    final gapRad = slices.length > 1 ? 0.03 : 0.0;

    for (final slice in slices) {
      final fullSweep = slice.fraction * 2 * math.pi * progress;
      final sweep = math.max(0.0, fullSweep - gapRad);
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += fullSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.slices != slices;
  }
}
