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
import '../home/spending_trend_card.dart';
import '../transaction_detail/detail_screen.dart';
import 'category_detail_screen.dart';

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const _fullMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

class MonthlyTrendDetailScreen extends ConsumerStatefulWidget {
  const MonthlyTrendDetailScreen({super.key});

  @override
  ConsumerState<MonthlyTrendDetailScreen> createState() =>
      _MonthlyTrendDetailScreenState();
}

class _MonthlyTrendDetailScreenState
    extends ConsumerState<MonthlyTrendDetailScreen> {
  String _direction = 'out'; // out | in
  String _sortMode = 'largest'; // largest | newest | category

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final catNames = {for (final c in categories) c.id: c.name};
    final walletNames = {for (final w in wallets) w.id: w.name};
    final isExpense = _direction == 'out';

    final monthFilteredTx = allTx
        .where(
          (t) =>
              t.direction == _direction &&
              t.occurredAt.year == month.year &&
              t.occurredAt.month == month.month,
        )
        .toList();

    final prevMonthDate = DateTime(month.year, month.month - 1);
    final prevMonthTotal = allTx
        .where(
          (t) =>
              t.direction == _direction &&
              t.occurredAt.year == prevMonthDate.year &&
              t.occurredAt.month == prevMonthDate.month,
        )
        .fold<int>(0, (s, t) => s + t.amount);

    final totalAmount = monthFilteredTx.fold<int>(0, (s, t) => s + t.amount);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final now = DateTime.now();
    final elapsedDays = (month.year == now.year && month.month == now.month)
        ? now.day.clamp(1, daysInMonth)
        : daysInMonth;
    final avgPerDay = elapsedDays > 0 ? (totalAmount / elapsedDays).round() : 0;

    final dailyTotals = <int, int>{};
    for (final tx in monthFilteredTx) {
      dailyTotals[tx.occurredAt.day] =
          (dailyTotals[tx.occurredAt.day] ?? 0) + tx.amount;
    }
    int? peakDay;
    var peakAmount = 0;
    dailyTotals.forEach((day, amt) {
      if (amt > peakAmount) {
        peakAmount = amt;
        peakDay = day;
      }
    });

    final shortMon = _shortMonths[month.month - 1];
    final fullMon = _fullMonths[month.month - 1];
    final prevShortMon = _shortMonths[prevMonthDate.month - 1];

    String? deltaText;
    if (prevMonthTotal > 0) {
      final pct =
          (((totalAmount - prevMonthTotal) / prevMonthTotal) * 100).round();
      final sign = pct > 0 ? '+' : '';
      deltaText = '$sign$pct% vs $prevShortMon';
    }

    final sortedTx = List<Transaction>.from(monthFilteredTx);
    if (_sortMode == 'largest') {
      sortedTx.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (_sortMode == 'newest') {
      sortedTx.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    }

    final amountByCat = <int, int>{};
    for (final tx in monthFilteredTx) {
      if (tx.categoryId != null) {
        amountByCat[tx.categoryId!] =
            (amountByCat[tx.categoryId!] ?? 0) + tx.amount;
      }
    }
    final sortedCats = categories
        .where((c) => (amountByCat[c.id] ?? 0) > 0)
        .toList()
      ..sort(
        (a, b) => (amountByCat[b.id] ?? 0).compareTo(amountByCat[a.id] ?? 0),
      );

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
                    'Tren bulanan',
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
                          '$shortMon ${month.year}',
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
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.paper.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                children: [
                  _TrendModePill(
                    key: const Key('trend_toggle_out'),
                    label: 'Pengeluaran',
                    selected: isExpense,
                    onTap: () => setState(() => _direction = 'out'),
                  ),
                  _TrendModePill(
                    key: const Key('trend_toggle_in'),
                    label: 'Pemasukan',
                    selected: !isExpense,
                    onTap: () => setState(() => _direction = 'in'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isExpense
                  ? 'Total pengeluaran $fullMon'
                  : 'Total pemasukan $fullMon',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  formatRupiah(totalAmount),
                  style: AppTextStyles.heroAmount.copyWith(
                    color: AppColors.paper,
                    fontSize: 32,
                  ),
                ),
                if (deltaText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.paper.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      deltaText,
                      style: AppTextStyles.navLabel.copyWith(
                        color: AppColors.paper,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _HeroKpi(
                    label: 'Rata-rata/hari',
                    value: formatRupiah(avgPerDay),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _HeroKpi(
                    label: 'Hari puncak',
                    value: peakDay == null ? '-' : '$peakDay $shortMon',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _HeroKpi(
                    label: 'Transaksi',
                    value: '${monthFilteredTx.length}x',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      sheetBody: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          SpendingTrendCard(
            month: month,
            monthTx: monthFilteredTx,
            showExpenseMode: isExpense,
            directionFilter: _direction,
            badgeAmount: totalAmount,
            title: isExpense
                ? 'Tren pengeluaran $fullMon'
                : 'Tren pemasukan $fullMon',
            badgeLabel: '',
            chartHeight: 112,
          ),
          const SizedBox(height: AppSpacing.lg),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SortPill(
                  label: 'Terbesar',
                  selected: _sortMode == 'largest',
                  onTap: () => setState(() => _sortMode = 'largest'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _SortPill(
                  label: 'Terbaru',
                  selected: _sortMode == 'newest',
                  onTap: () => setState(() => _sortMode = 'newest'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _SortPill(
                  label: 'Per kategori',
                  selected: _sortMode == 'category',
                  onTap: () => setState(() => _sortMode = 'category'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            _sortMode == 'category'
                ? 'Ringkasan per kategori'
                : _sortMode == 'newest'
                    ? (isExpense
                        ? 'Pengeluaran terbaru bulan ini'
                        : 'Pemasukan terbaru bulan ini')
                    : (isExpense
                        ? 'Pengeluaran terbesar bulan ini'
                        : 'Pemasukan terbesar bulan ini'),
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.md),
          if (monthFilteredTx.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: Text(
                isExpense
                    ? 'Belum ada pengeluaran di bulan ini.'
                    : 'Belum ada pemasukan di bulan ini.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
            )
          else if (_sortMode == 'category')
            Container(
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < sortedCats.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: AppColors.line),
                    InkWell(
                      onTap: () => AppRoutes.pushSlide(
                        context,
                        CategoryDetailScreen(category: sortedCats[i]),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.sageTint,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.input,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                AppIcons.fromName(sortedCats[i].icon),
                                size: 18,
                                color: AppColors.sageInk,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sortedCats[i].name,
                                    style: AppTextStyles.sectionTitle.copyWith(
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${totalAmount > 0 ? ((amountByCat[sortedCats[i].id]! / totalAmount) * 100).round() : 0}% dari total',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatRupiah(
                                amountByCat[sortedCats[i].id] ?? 0,
                                signed: true,
                                direction: _direction,
                              ),
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 14,
                                color: isExpense
                                    ? AppColors.danger
                                    : AppColors.sageInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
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
                  for (var i = 0; i < sortedTx.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: AppColors.line),
                    InkWell(
                      onTap: () => AppRoutes.pushSlide(
                        context,
                        DetailScreen(transactionId: sortedTx[i].id),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sortedTx[i].merchant?.trim().isNotEmpty ==
                                            true
                                        ? sortedTx[i].merchant!.trim()
                                        : 'Transaksi',
                                    style: AppTextStyles.sectionTitle.copyWith(
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${catNames[sortedTx[i].categoryId] ?? 'Lainnya'} · ${formatShortDate(sortedTx[i].occurredAt)} · ${walletNames[sortedTx[i].walletId] ?? 'Tunai (Cash)'}',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              formatRupiah(
                                sortedTx[i].amount,
                                signed: true,
                                direction: sortedTx[i].direction,
                              ),
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 14,
                                color: isExpense
                                    ? AppColors.danger
                                    : AppColors.sageInk,
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _TrendModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TrendModePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          height: 36,
          decoration: BoxDecoration(
            color: selected ? AppColors.paper : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: selected ? AppColors.ink : AppColors.paper,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroKpi extends StatelessWidget {
  final String label;
  final String value;

  const _HeroKpi({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.paper.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.navLabel.copyWith(
              color: AppColors.paper.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.sectionTitle.copyWith(
              fontSize: 13,
              color: AppColors.paper,
            ),
          ),
        ],
      ),
    );
  }
}

class _SortPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.charcoal : AppColors.soft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: selected ? AppColors.paper : AppColors.inkSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
