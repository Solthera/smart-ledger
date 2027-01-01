import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../shared/app_routes.dart';
import '../../shared/formatters.dart';
import '../../shared/month_picker_sheet.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../transaction_detail/detail_screen.dart';

const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

class SpendingCalendarScreen extends ConsumerStatefulWidget {
  const SpendingCalendarScreen({super.key});

  @override
  ConsumerState<SpendingCalendarScreen> createState() =>
      _SpendingCalendarScreenState();
}

class _SpendingCalendarScreenState
    extends ConsumerState<SpendingCalendarScreen> {
  int? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final now = DateTime.now();

    final spendDays = <int>{};
    final txByDay = <int, List<Transaction>>{};
    for (final tx in allTx) {
      if (tx.occurredAt.year == month.year &&
          tx.occurredAt.month == month.month) {
        txByDay.putIfAbsent(tx.occurredAt.day, () => []).add(tx);
        if (tx.direction == 'out') {
          spendDays.add(tx.occurredAt.day);
        }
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

    final effectiveSelectedDay =
        (_selectedDay != null && _selectedDay! <= daysInMonth)
            ? _selectedDay
            : null;
    final selectedDayTxs = effectiveSelectedDay != null
        ? (List<Transaction>.from(txByDay[effectiveSelectedDay] ?? [])
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)))
        : const <Transaction>[];

    final catById = {for (final c in categories) c.id: c};
    final walletById = {for (final w in wallets) w.id: w};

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
                  key: const Key('calendar_month_chip'),
                  onTap: () async {
                    final picked = await showMonthPickerSheet(
                      context,
                      initialMonth: month,
                    );
                    if (picked != null) {
                      ref.read(selectedMonthProvider.notifier).state = picked;
                      setState(() => _selectedDay = null);
                    }
                  },
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.paper.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatMonthYear(month),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.paper,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          AppIcons.chevronDown,
                          size: 14,
                          color: AppColors.paper,
                        ),
                      ],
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
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Hari tanpa pengeluaran',
                  style: AppTextStyles.sectionTitle,
                ),
              ),
              InkWell(
                key: const Key('calendar_prev_month'),
                onTap: () {
                  ref.read(selectedMonthProvider.notifier).state = DateTime(
                    month.year,
                    month.month - 1,
                  );
                  setState(() => _selectedDay = null);
                },
                customBorder: const CircleBorder(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.soft,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.chevronLeft,
                    size: 16,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                key: const Key('calendar_next_month'),
                onTap: () {
                  ref.read(selectedMonthProvider.notifier).state = DateTime(
                    month.year,
                    month.month + 1,
                  );
                  setState(() => _selectedDay = null);
                },
                customBorder: const CircleBorder(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.soft,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    AppIcons.chevronRight,
                    size: 16,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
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
            padding: EdgeInsets.zero,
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
              final isSelected = effectiveSelectedDay == day;
              final hasSpend = !isFuture && spendDays.contains(day);

              Color bg;
              Color fg;
              if (isSelected) {
                bg = AppColors.charcoal;
                fg = AppColors.paper;
              } else if (isFuture) {
                bg = AppColors.soft;
                fg = AppColors.inkMuted;
              } else if (hasSpend) {
                bg = AppColors.dangerTint;
                fg = AppColors.danger;
              } else {
                bg = AppColors.sage;
                fg = AppColors.paper;
              }

              return InkWell(
                key: Key('calendar_day_$day'),
                onTap: () => setState(() => _selectedDay = day),
                customBorder: const CircleBorder(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    border: isToday && !isSelected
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
          if (effectiveSelectedDay != null) ...[
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Transaksi $effectiveSelectedDay ${formatMonthYear(month)}',
                  style: AppTextStyles.sectionTitle,
                ),
                Text(
                  '${selectedDayTxs.length} transaksi',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (selectedDayTxs.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.sageTint,
                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.calendar,
                        size: 18,
                        color: AppColors.sageInk,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Text(
                        'Tidak ada transaksi di tanggal ini.',
                        style: AppTextStyles.body,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < selectedDayTxs.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: AppColors.line),
                      _CalendarTxRow(
                        tx: selectedDayTxs[i],
                        category: catById[selectedDayTxs[i].categoryId],
                        walletName:
                            walletById[selectedDayTxs[i].walletId]?.name ??
                                'Tunai (Cash)',
                        onTap: () => AppRoutes.pushSlide(
                          context,
                          DetailScreen(transactionId: selectedDayTxs[i].id),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _CalendarTxRow extends StatelessWidget {
  final Transaction tx;
  final Category? category;
  final String walletName;
  final VoidCallback onTap;

  const _CalendarTxRow({
    required this.tx,
    required this.category,
    required this.walletName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isIn = tx.direction == 'in';
    final title = tx.merchant?.trim().isNotEmpty == true
        ? tx.merchant!.trim()
        : (category?.name ?? 'Transaksi');
    final timeStr =
        '${tx.occurredAt.hour.toString().padLeft(2, '0')}.${tx.occurredAt.minute.toString().padLeft(2, '0')}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isIn ? AppColors.sageTint : AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              alignment: Alignment.center,
              child: Icon(
                AppIcons.fromName(category?.icon ?? 'circle-dot'),
                size: 18,
                color: isIn ? AppColors.sageInk : AppColors.ink,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.sectionTitle.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${category?.name ?? 'Lainnya'} · $walletName · $timeStr',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              formatRupiah(tx.amount, signed: true, direction: tx.direction),
              style: AppTextStyles.sectionTitle.copyWith(
                fontSize: 14,
                color: isIn ? AppColors.sageInk : AppColors.danger,
              ),
            ),
          ],
        ),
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
