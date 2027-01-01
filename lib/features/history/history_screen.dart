import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../shared/app_bottom_sheet.dart';
import '../../shared/app_routes.dart';
import '../../shared/formatters.dart';
import '../../shared/month_picker_sheet.dart';
import '../manual_entry/manual_entry_screen.dart';
import '../transaction_detail/detail_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _searchController = TextEditingController();
  DateTime? _monthFilter;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _monogram(String title) {
    final parts = title.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'TX';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _openCategoryFilterSheet(
    List<Category> categories,
    int? activeCategoryId,
    String activeDirection,
  ) async {
    await showAppBottomSheet<void>(
      context,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Filter kategori',
                textAlign: TextAlign.center,
                style: AppTextStyles.sectionTitle,
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _CategoryFilterRow(
                      label: 'Semua kategori',
                      selected:
                          activeCategoryId == null &&
                          activeDirection != 'special',
                      onTap: () {
                        ref.read(historyCategoryFilterProvider.notifier).state =
                            null;
                        if (activeDirection == 'special') {
                          ref
                              .read(historyDirectionFilterProvider.notifier)
                              .state = 'all';
                        }
                        Navigator.of(sheetCtx).pop();
                      },
                    ),
                    for (final cat in categories) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _CategoryFilterRow(
                        label: cat.name,
                        icon: AppIcons.fromName(cat.icon),
                        selected:
                            activeCategoryId == cat.id &&
                            activeDirection != 'special',
                        onTap: () {
                          ref
                              .read(historyCategoryFilterProvider.notifier)
                              .state = cat.id;
                          if (activeDirection == 'special') {
                            ref
                                .read(historyDirectionFilterProvider.notifier)
                                .state = 'all';
                          }
                          Navigator.of(sheetCtx).pop();
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    _CategoryFilterRow(
                      label: 'Gagal & Refund',
                      selected: activeDirection == 'special',
                      isDanger: true,
                      onTap: () {
                        ref.read(historyCategoryFilterProvider.notifier).state =
                            null;
                        ref
                            .read(historyDirectionFilterProvider.notifier)
                            .state = 'special';
                        Navigator.of(sheetCtx).pop();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncTx = ref.watch(transactionsStreamProvider);
    final filter = ref.watch(historyDirectionFilterProvider);
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final filterCategories = categories
        .where(
          (c) => filter == 'all' || filter == 'special'
              ? (c.type == 'out' || c.type == 'in')
              : c.type == filter,
        )
        .toList();
    final categoryFilter = ref.watch(historyCategoryFilterProvider);
    final catNames = {for (final c in categories) c.id: c.name};
    final dropdownLabel = filter == 'special'
        ? 'Gagal & Refund'
        : categoryFilter != null
            ? (catNames[categoryFilter] ?? 'Kategori')
            : 'Kategori';
    final dropdownSelected = filter == 'special' || categoryFilter != null;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Riwayat', style: AppTextStyles.screenTitle),
                  ),
                  SizedBox(
                    height: 44,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.charcoal,
                        foregroundColor: AppColors.paper,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                      ),
                      onPressed: () => AppRoutes.pushSlide(
                        context,
                        const ManualEntryScreen(),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.plus, size: 15),
                          SizedBox(width: 6),
                          Text('Catat'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: TextField(
                key: const Key('history_search_input'),
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Cari merchant atau catatan',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Row(
                children: [
                  _FilterPill(
                    label: 'Semua',
                    selected:
                        filter == 'all' &&
                        categoryFilter == null &&
                        _monthFilter == null,
                    onTap: () {
                      ref.read(historyDirectionFilterProvider.notifier).state =
                          'all';
                      ref.read(historyCategoryFilterProvider.notifier).state =
                          null;
                      if (_monthFilter != null) {
                        setState(() => _monthFilter = null);
                      }
                      if (_searchController.text.isNotEmpty) {
                        _searchController.clear();
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterPill(
                    label: 'Keluar',
                    selected: filter == 'out',
                    onTap: () {
                      ref.read(historyDirectionFilterProvider.notifier).state =
                          'out';
                      if (categoryFilter != null) {
                        final cat = categories
                            .where((c) => c.id == categoryFilter)
                            .firstOrNull;
                        if (cat != null && cat.type != 'out') {
                          ref
                              .read(historyCategoryFilterProvider.notifier)
                              .state = null;
                        }
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterPill(
                    label: 'Masuk',
                    selected: filter == 'in',
                    onTap: () {
                      ref.read(historyDirectionFilterProvider.notifier).state =
                          'in';
                      if (categoryFilter != null) {
                        final cat = categories
                            .where((c) => c.id == categoryFilter)
                            .firstOrNull;
                        if (cat != null && cat.type != 'in') {
                          ref
                              .read(historyCategoryFilterProvider.notifier)
                              .state = null;
                        }
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterPill(
                    key: const Key('history_category_dropdown'),
                    label: dropdownLabel,
                    selected: dropdownSelected,
                    trailingIcon: AppIcons.chevronDown,
                    onTap: () => _openCategoryFilterSheet(
                      filterCategories,
                      categoryFilter,
                      filter,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterPill(
                    key: const Key('history_month_dropdown'),
                    label: _monthFilter != null
                        ? formatMonthYear(_monthFilter!)
                        : 'Periode',
                    selected: _monthFilter != null,
                    trailingIcon: AppIcons.chevronDown,
                    onTap: () async {
                      final picked = await showMonthPickerSheet(
                        context,
                        initialMonth: _monthFilter ?? DateTime.now(),
                      );
                      if (picked != null && mounted) {
                        setState(() => _monthFilter = picked);
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: filter == 'special'
                  ? _RefundFailedList()
                  : asyncTx.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text('Gagal memuat riwayat: $err', style: AppTextStyles.body),
                ),
                data: (allTx) {
                  final query = _searchController.text.trim().toLowerCase();
                  final filtered = allTx.where((t) {
                    if (filter != 'all' && t.direction != filter) {
                      return false;
                    }
                    if (categoryFilter != null &&
                        t.categoryId != categoryFilter) {
                      return false;
                    }
                    if (_monthFilter != null &&
                        (t.occurredAt.year != _monthFilter!.year ||
                            t.occurredAt.month != _monthFilter!.month)) {
                      return false;
                    }
                    if (query.isNotEmpty) {
                      final m = (t.merchant ?? '').toLowerCase();
                      final n = (t.note ?? '').toLowerCase();
                      if (!m.contains(query) && !n.contains(query)) {
                        return false;
                      }
                    }
                    return true;
                  }).toList();

                  if (filtered.isEmpty) {
                    return _EmptyHistory(
                      onAddTap: () => AppRoutes.pushSlide(
                        context,
                        const ManualEntryScreen(),
                      ),
                    );
                  }

                  final net = filtered.fold<int>(
                    0,
                    (sum, t) => t.direction == 'in' ? sum + t.amount : sum - t.amount,
                  );

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      0,
                      AppSpacing.xl,
                      AppSpacing.xxl,
                    ),
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, index) {
                      if (index == 0) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.md,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.soft,
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${filtered.length} transaksi ditampilkan',
                                style: AppTextStyles.caption,
                              ),
                              Text(
                                formatRupiah(
                                  net.abs(),
                                  signed: true,
                                  direction: net >= 0 ? 'in' : 'out',
                                ),
                                style: AppTextStyles.sectionTitle.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final tx = filtered[index - 1];
                      return _TransactionTile(
                        tx: tx,
                        categoryName: catNames[tx.categoryId] ?? 'Lainnya',
                        monogram: _monogram(tx.merchant ?? 'Transaksi'),
                        onTap: () => AppRoutes.pushSlide(
                          context,
                          DetailScreen(transactionId: tx.id),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData? trailingIcon;
  final VoidCallback onTap;

  const _FilterPill({
    super.key,
    required this.label,
    required this.selected,
    this.trailingIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.charcoal : AppColors.soft,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: selected ? AppColors.paper : AppColors.inkSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 5),
                Icon(
                  trailingIcon,
                  size: 14,
                  color: selected ? AppColors.paper : AppColors.inkSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterRow extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final bool isDanger;
  final VoidCallback onTap;

  const _CategoryFilterRow({
    required this.label,
    this.icon,
    required this.selected,
    this.isDanger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? AppColors.sageTint
        : isDanger
            ? AppColors.dangerTint
            : AppColors.soft;
    final fg = selected
        ? AppColors.sageInk
        : isDanger
            ? AppColors.danger
            : AppColors.ink;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: selected ? Border.all(color: AppColors.sage) : null,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected)
              const Icon(AppIcons.check, size: 17, color: AppColors.sageInk),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Transaction tx;
  final String categoryName;
  final String monogram;
  final VoidCallback onTap;

  const _TransactionTile({
    required this.tx,
    required this.categoryName,
    required this.monogram,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOut = tx.direction == 'out';
    final title = tx.merchant?.trim().isNotEmpty == true
        ? tx.merchant!.trim()
        : 'Transaksi';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isOut ? AppColors.dangerTint : AppColors.sageTint,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              alignment: Alignment.center,
              child: Text(
                monogram,
                style: AppTextStyles.caption.copyWith(
                  color: isOut ? AppColors.danger : AppColors.sageInk,
                  fontWeight: FontWeight.w700,
                ),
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
                    '$categoryName · ${formatDayTime(tx.occurredAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              formatRupiah(tx.amount, signed: true, direction: tx.direction),
              style: AppTextStyles.sectionTitle.copyWith(
                fontSize: 14,
                color: isOut ? AppColors.danger : AppColors.sageInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RefundFailedList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSpecial = ref.watch(refundFailedNotificationsProvider);
    return asyncSpecial.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Text('Gagal memuat: $err', style: AppTextStyles.body),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: Text(
                'Belum ada transaksi gagal atau dana kembali.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, index) {
            final item = items[index];
            final isRefund = item.parseStatus == 'refund';
            return Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isRefund
                              ? AppColors.sageTint
                              : AppColors.dangerTint,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          isRefund ? 'Dana kembali' : 'Pembayaran gagal',
                          style: AppTextStyles.navLabel.copyWith(
                            color: isRefund
                                ? AppColors.sageInk
                                : AppColors.danger,
                          ),
                        ),
                      ),
                      Text(
                        formatDayTime(item.receivedAt),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    item.body.isNotEmpty ? item.body : item.title,
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 40,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.soft,
                        foregroundColor: AppColors.inkSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                        ),
                      ),
                      onPressed: () => ref
                          .read(rawNotificationRepositoryProvider)
                          .updateStatus(item.id, 'ignored'),
                      child: const Text('Abaikan'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  final VoidCallback onAddTap;

  const _EmptyHistory({required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.sageTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                AppIcons.receiptText,
                size: 28,
                color: AppColors.sageInk,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Belum ada transaksi', style: AppTextStyles.screenTitle),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Mulai catat pengeluaran atau pemasukan pertamamu secara manual.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.charcoal,
                  foregroundColor: AppColors.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                ),
                onPressed: onAddTap,
                child: const Text('Catat manual'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
