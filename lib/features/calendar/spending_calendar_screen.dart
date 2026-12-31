import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../providers.dart';
import '../../shared/formatters.dart';
import '../../shared/month_picker_sheet.dart';
import '../../shared/sage_hero_scaffold.dart';

const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

class SpendingCalendarScreen extends ConsumerWidget {
  const SpendingCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final now = DateTime.now();

    final spendDays = <int>{};
    for (final tx in allTx) {
      if (tx.direction == 'out' &&
          tx.occurredAt.year == month.year &&
          tx.occurredAt.month == month.month) {
        spendDays.add(tx.occurredAt.day);
      }
    }

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final isCurrentMonth = month.year == now.year && month.month == now.month;
    final isFutureMonth =
        month.year > now.year || (month.year == now.year && month.month > now.month);
    final activeUpToDay = isFutureMonth
        ? 0
        : isCurrentMonth
            ? now.day
            : daysInMonth;

    // Calculate current consecutive no-spend streak up to activeUpToDay.
    var streak = 0;
    for (var d = activeUpToDay; d >= 1; d--) {
      if (!spendDays.contains(d)) {
        streak++;
      } else {
        break;
      }
    }

    final noSpendCount =
        activeUpToDay == 0 ? 0 : activeUpToDay - spendDays.where((d) => d <= activeUpToDay).length;
    final spendCount = spendDays.where((d) => d <= activeUpToDay).length;
    final firstWeekdayOffset = DateTime(month.year, month.month, 1).weekday - 1;

    return SageHeroScaffold(
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.paper,
                    minimumSize: const Size(68, 44),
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
                    'Kalender',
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
                  onTap: () async {
                    final picked = await showMonthPickerSheet(
                      context,
                      initialMonth: month,
                    );
                    if (picked != null) {
                      ref.read(selectedMonthProvider.notifier).state = picked;
                    }
                  },
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 6,
                    ),
                    child: Text(
                      formatMonthYear(month),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.paper,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '$streak hari',
              style: AppTextStyles.heroAmount.copyWith(color: AppColors.paper),
            ),
            const SizedBox(height: 2),
            Text(
              'tanpa pengeluaran berturut-turut',
              style: AppTextStyles.body.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                _StreakPill(label: '$noSpendCount hari hemat'),
                const SizedBox(width: AppSpacing.sm),
                _StreakPill(label: '$spendCount hari belanja'),
              ],
            ),
          ],
        ),
      ),
      sheetBody: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const Text(
            'Hari tanpa pengeluaran',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              for (final day in _weekdays)
                Expanded(
                  child: Text(
                    day,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: firstWeekdayOffset + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
            ),
            itemBuilder: (_, index) {
              if (index < firstWeekdayOffset) {
                return const SizedBox.shrink();
              }
              final day = index - firstWeekdayOffset + 1;
              final isFuture = isFutureMonth || (isCurrentMonth && day > now.day);
              final isToday = isCurrentMonth && day == now.day;
              final hasSpend = !isFuture && spendDays.contains(day);

              Color bg;
              Color fg;
              if (isFuture) {
                bg = AppColors.soft;
                fg = AppColors.inkMuted;
              } else if (hasSpend) {
                bg = AppColors.dangerTint;
                fg = AppColors.danger;
              } else {
                bg = AppColors.sage;
                fg = AppColors.paper;
              }

              return Container(
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: isToday
                      ? Border.all(color: AppColors.charcoal, width: 2)
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$day',
                  style: AppTextStyles.caption.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: const [
              _LegendDot(color: AppColors.sage, label: 'Tanpa pengeluaran'),
              SizedBox(width: AppSpacing.xl),
              _LegendDot(color: AppColors.danger, label: 'Ada pengeluaran'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakPill extends StatelessWidget {
  final String label;

  const _StreakPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.paper.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.paper,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs + 2),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}
