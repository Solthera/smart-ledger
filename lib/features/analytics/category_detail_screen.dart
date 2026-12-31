import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../shared/app_routes.dart';
import '../../shared/formatters.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../home/spending_trend_card.dart';
import '../transaction_detail/detail_screen.dart';

class CategoryDetailScreen extends ConsumerStatefulWidget {
  final Category category;

  const CategoryDetailScreen({super.key, required this.category});

  @override
  ConsumerState<CategoryDetailScreen> createState() =>
      _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends ConsumerState<CategoryDetailScreen> {
  String _sortMode = 'largest'; // largest | newest | smallest

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final walletNames = {for (final w in wallets) w.id: w.name};

    final monthExpenses = allTx
        .where(
          (t) =>
              t.direction == 'out' &&
              t.occurredAt.year == month.year &&
              t.occurredAt.month == month.month,
        )
        .toList();
    final totalMonthOut = monthExpenses.fold<int>(0, (s, t) => s + t.amount);

    final catTx = monthExpenses
        .where((t) => t.categoryId == widget.category.id)
        .toList();
    final catTotal = catTx.fold<int>(0, (s, t) => s + t.amount);
    final pct = totalMonthOut > 0
        ? ((catTotal / totalMonthOut) * 100).round()
        : 0;
    final avgPerTx = catTx.isEmpty ? 0 : (catTotal / catTx.length).round();

    final sortedTx = List<Transaction>.from(catTx);
    switch (_sortMode) {
      case 'newest':
        sortedTx.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
        break;
      case 'smallest':
        sortedTx.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      default:
        sortedTx.sort((a, b) => b.amount.compareTo(a.amount));
        break;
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
                    minimumSize: const Size(68, 44),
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
                Expanded(
                  child: Text(
                    widget.category.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                const SizedBox(width: 68),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Total pengeluaran · ${formatMonthYear(month)}',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              formatRupiah(catTotal),
              style: AppTextStyles.heroAmount.copyWith(color: AppColors.paper),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$pct% dari total pengeluaran · ${catTx.length} transaksi',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
      sheetBody: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          SpendingTrendCard(
            month: month,
            monthTx: catTx,
            showExpenseMode: true,
            badgeAmount: catTotal,
            title: 'Tren ${widget.category.name}',
            badgeLabel: 'Rata-rata ${formatRupiah(avgPerTx)}',
            chartHeight: 96,
          ),
          const SizedBox(height: AppSpacing.lg),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _CatSortPill(
                  label: 'Terbesar',
                  selected: _sortMode == 'largest',
                  onTap: () => setState(() => _sortMode = 'largest'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _CatSortPill(
                  label: 'Terbaru',
                  selected: _sortMode == 'newest',
                  onTap: () => setState(() => _sortMode = 'newest'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _CatSortPill(
                  label: 'Terkecil',
                  selected: _sortMode == 'smallest',
                  onTap: () => setState(() => _sortMode = 'smallest'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Daftar pengeluaran ${widget.category.name}',
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.md),
          if (sortedTx.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: Text(
                'Belum ada pengeluaran untuk kategori ini di bulan terpilih.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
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
                                    '${formatDayTime(sortedTx[i].occurredAt)} · ${walletNames[sortedTx[i].walletId] ?? 'Tunai (Cash)'}',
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
                                color: AppColors.danger,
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

class _CatSortPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CatSortPill({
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
