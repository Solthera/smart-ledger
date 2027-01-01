import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../services/app_update_service.dart';
import '../../services/notification_bridge.dart';
import '../../shared/app_bottom_nav.dart';
import '../../shared/app_bottom_sheet.dart';
import '../../shared/app_routes.dart';
import '../../shared/category_picker_sheet.dart';
import '../../shared/formatters.dart';
import '../../shared/month_picker_sheet.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../analytics/category_detail_screen.dart';
import '../analytics/monthly_trend_detail_screen.dart';
import '../ask_book/ask_book_screen.dart';
import '../bills/bill_reminders_screen.dart';
import '../calendar/spending_calendar_screen.dart';
import '../categories/manage_categories_screen.dart';
import '../history/history_screen.dart';
import '../inbox/inbox_screen.dart';
import '../manual_entry/manual_entry_screen.dart';
import '../receipt/receipt_scan_screen.dart';
import '../settings/settings_screen.dart';
import '../wallets/wallet_balance_detail_screen.dart';
import 'spending_trend_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final NotificationBridge? bridge;

  const HomeScreen({super.key, this.bridge});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  int _previousTabIndex = 0;
  int _slideDirection = 1;
  bool _showExpenseMode = false;
  bool _quickSheetOpen = false;
  late final AnimationController _tabController =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 280),
        value: 1.0,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {});
        }
      });
  late final Animation<double> _tabCurve = CurvedAnimation(
    parent: _tabController,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _selectTab(int nextIndex) {
    if (nextIndex == _tabIndex) return;
    setState(() {
      _previousTabIndex = _tabIndex;
      _slideDirection = nextIndex > _tabIndex ? 1 : -1;
      _tabIndex = nextIndex;
    });
    _tabController.forward(from: 0.0);
  }

  Future<void> _openQuickSheet() async {
    setState(() => _quickSheetOpen = true);
    await showAppBottomSheet<void>(
      context,
      builder: (sheetContext) => Padding(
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
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tambah & Menu',
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(sheetContext).pop(),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.soft,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.close,
                        size: 18,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _QuickActionTile(
                icon: AppIcons.pencil,
                title: 'Catat manual',
                subtitle: 'Input pemasukan atau pengeluaran',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  AppRoutes.pushSlide(context, const ManualEntryScreen());
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              _QuickActionTile(
                icon: AppIcons.camera,
                title: 'Foto struk',
                subtitle: 'Scan struk belanja otomatis',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  AppRoutes.pushSlide(context, const ReceiptScanScreen());
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              _QuickActionTile(
                icon: AppIcons.calendar,
                title: 'Kalender spending',
                subtitle: 'Lihat hari tanpa pengeluaran',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  AppRoutes.pushSlide(
                    context,
                    const SpendingCalendarScreen(),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              _QuickActionTile(
                icon: AppIcons.bell,
                title: 'Pengingat tagihan',
                subtitle: 'Atur jadwal tagihan rutin',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _selectTab(3);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              _QuickActionTile(
                icon: AppIcons.messageCircle,
                title: 'Tanya Buku',
                subtitle: 'Tanya pengeluaran, saldo, atau tagihan',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  AppRoutes.pushSlide(context, const AskBookScreen());
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              _QuickActionTile(
                icon: AppIcons.layoutGrid,
                title: 'Kelola kategori',
                subtitle: 'Tambah, ubah, atau hapus kategori',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  AppRoutes.pushSlide(context, const ManageCategoriesScreen());
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) {
      setState(() => _quickSheetOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      _BerandaTab(
        key: const ValueKey('tab_beranda'),
        showExpenseMode: _showExpenseMode,
        onToggleMode: (v) => setState(() => _showExpenseMode = v),
        onOpenCategoryHistory: (categoryId) {
          ref.read(historyDirectionFilterProvider.notifier).state = 'all';
          ref.read(historyCategoryFilterProvider.notifier).state = categoryId;
          _selectTab(1);
        },
        onOpenDirectionHistory: (direction) {
          ref.read(historyCategoryFilterProvider.notifier).state = null;
          ref.read(historyDirectionFilterProvider.notifier).state = direction;
          _selectTab(1);
        },
        bridge: widget.bridge,
      ),
      const HistoryScreen(key: ValueKey('tab_riwayat')),
      const InboxScreen(key: ValueKey('tab_inbox')),
      const BillRemindersScreen(key: ValueKey('tab_tagihan')),
    ];

    final isAnimating = _tabController.isAnimating;
    final orderedIndices = <int>[
      for (var i = 0; i < tabs.length; i++)
        if (i != _tabIndex && i != _previousTabIndex) i,
      if (_previousTabIndex != _tabIndex) _previousTabIndex,
      _tabIndex,
    ];

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          for (final i in orderedIndices)
            _buildTabLayer(
              index: i,
              child: tabs[i],
              isAnimating: isAnimating,
            ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _tabIndex,
        inboxBadgeCount:
            ref.watch(needsReviewNotificationsProvider).valueOrNull?.length ?? 0,
        isFabActive: _quickSheetOpen,
        onTap: _selectTab,
        onFabTap: _openQuickSheet,
      ),
    );
  }

  Widget _buildTabLayer({
    required int index,
    required Widget child,
    required bool isAnimating,
  }) {
    final isActive = index == _tabIndex;
    final isOutgoing =
        isAnimating && index == _previousTabIndex && _previousTabIndex != _tabIndex;
    final isVisible = isActive || isOutgoing;

    final Animation<double> opacity = (isActive && isAnimating)
        ? _tabCurve
        : const AlwaysStoppedAnimation<double>(1.0);
    final Animation<Offset> offset = (isActive && isAnimating)
        ? Tween<Offset>(
            begin: Offset(_slideDirection * 0.055, 0),
            end: Offset.zero,
          ).animate(_tabCurve)
        : isOutgoing
            ? Tween<Offset>(
                begin: Offset.zero,
                end: Offset(-_slideDirection * 0.03, 0),
              ).animate(_tabCurve)
            : const AlwaysStoppedAnimation<Offset>(Offset.zero);

    return KeyedSubtree(
      key: ValueKey('tab_slot_$index'),
      child: Offstage(
        offstage: !isVisible,
        child: TickerMode(
          enabled: isVisible,
          child: IgnorePointer(
            ignoring: !isActive,
            child: FadeTransition(
              opacity: opacity,
              child: SlideTransition(
                position: offset,
                child: RepaintBoundary(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BerandaTab extends ConsumerWidget {
  final bool showExpenseMode;
  final ValueChanged<bool> onToggleMode;
  final ValueChanged<int?> onOpenCategoryHistory;
  final ValueChanged<String> onOpenDirectionHistory;
  final NotificationBridge? bridge;

  const _BerandaTab({
    super.key,
    required this.showExpenseMode,
    required this.onToggleMode,
    required this.onOpenCategoryHistory,
    required this.onOpenDirectionHistory,
    this.bridge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final allCategories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final categories = allCategories.where((c) => c.type == 'out').toList();
    final availableUpdate = ref.watch(availableUpdateProvider).valueOrNull;

    final monthTx = allTx
        .where(
          (t) =>
              t.occurredAt.year == selectedMonth.year &&
              t.occurredAt.month == selectedMonth.month,
        )
        .toList();

    final totalIn = monthTx
        .where((t) => t.direction == 'in')
        .fold<int>(0, (s, t) => s + t.amount);
    final totalOut = monthTx
        .where((t) => t.direction == 'out')
        .fold<int>(0, (s, t) => s + t.amount);
    final initialWalletSum = wallets.fold<int>(
      0,
      (s, w) => s + w.initialBalance,
    );
    final allTimeIn = allTx
        .where((t) => t.direction == 'in')
        .fold<int>(0, (s, t) => s + t.amount);
    final allTimeOut = allTx
        .where((t) => t.direction == 'out')
        .fold<int>(0, (s, t) => s + t.amount);
    final totalActualBalance = initialWalletSum + allTimeIn - allTimeOut;
    final hasAnyData = allTx.isNotEmpty || initialWalletSum != 0;
    final isEmpty = monthTx.isEmpty;

    return SageHeroScaffold(
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Catat Uang',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                if (availableUpdate != null) ...[
                  InkWell(
                    key: const Key('home_update_badge'),
                    onTap: () => _showUpdateSheet(context, ref, availableUpdate),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.charcoal,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        'Update v${availableUpdate.latestVersion}',
                        style: AppTextStyles.navLabel.copyWith(
                          color: AppColors.paper,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                InkWell(
                  key: const Key('home_month_chip'),
                  onTap: () async {
                    final picked = await showMonthPickerSheet(
                      context,
                      initialMonth: selectedMonth,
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
                          formatMonthYear(selectedMonth),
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
                const SizedBox(width: AppSpacing.sm),
                InkWell(
                  key: const Key('home_settings_button'),
                  onTap: () => AppRoutes.pushSlide(
                    context,
                    SettingsScreen(bridge: bridge),
                  ),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.paper.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      AppIcons.settings,
                      size: 18,
                      color: AppColors.paper,
                    ),
                  ),
                ),
              ],
            ),
            if (hasAnyData) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.paper.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  children: [
                    _ModePill(
                      label: 'Saldo',
                      selected: !showExpenseMode,
                      onTap: () => onToggleMode(false),
                    ),
                    _ModePill(
                      label: 'Pengeluaran',
                      selected: showExpenseMode,
                      onTap: () => onToggleMode(true),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            InkWell(
              key: const Key('home_saldo_block'),
              onTap: () => AppRoutes.pushSlide(
                context,
                const WalletBalanceDetailScreen(),
              ),
              borderRadius: BorderRadius.circular(AppRadius.chip),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          showExpenseMode && hasAnyData
                              ? 'Pengeluaran bulan ini'
                              : 'Total saldo',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.paper.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          AppIcons.chevronRight,
                          size: 14,
                          color: AppColors.paper.withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      formatRupiah(
                        showExpenseMode && hasAnyData
                            ? totalOut
                            : totalActualBalance,
                      ),
                      style: AppTextStyles.heroAmount.copyWith(
                        color: AppColors.paper,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!hasAnyData) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                '0 transaksi tercatat bulan ini',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.paper.withValues(alpha: 0.9),
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: _MiniKpi(
                      key: const Key('home_kpi_in'),
                      label: 'Masuk',
                      value: formatRupiah(totalIn),
                      onTap: () => onOpenDirectionHistory('in'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MiniKpi(
                      key: const Key('home_kpi_out'),
                      label: 'Keluar',
                      value: formatRupiah(totalOut),
                      onTap: () => onOpenDirectionHistory('out'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MiniKpi(
                      key: const Key('home_kpi_all'),
                      label: 'Transaksi',
                      value: '${monthTx.length}',
                      onTap: () => onOpenDirectionHistory('all'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      sheetBody: isEmpty
          ? _EmptyHomeSheet(bridge: bridge)
          : _CategoryBreakdownSheet(
              month: selectedMonth,
              monthTx: monthTx,
              categories: categories,
              totalOut: totalOut,
              showExpenseMode: showExpenseMode,
              badgeAmount: showExpenseMode ? totalOut : totalActualBalance,
              onSeeAll: () async {
                if (categories.isEmpty) return;
                final pickedId = await showCategoryPickerSheet(
                  context,
                  categories: categories,
                  categoryType: 'out',
                );
                if (pickedId != null) {
                  onOpenCategoryHistory(pickedId);
                }
              },
            ),
    );
  }
}

void _showUpdateSheet(
  BuildContext context,
  WidgetRef ref,
  AppUpdateInfo update,
) {
  var downloading = false;
  String? errorMsg;

  showAppBottomSheet<void>(
    context,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheetState) => Padding(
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pembaruan v${update.latestVersion}',
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(sheetCtx).pop(),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.soft,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.close,
                        size: 18,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Versi terpasang: v${update.currentVersion}',
                style: AppTextStyles.caption,
              ),
              if (update.notes.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Text(
                    update.notes,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body,
                  ),
                ),
              ],
              if (errorMsg != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  errorMsg!,
                  style: AppTextStyles.caption.copyWith(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.charcoal,
                    foregroundColor: AppColors.paper,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  ),
                  onPressed: downloading
                      ? null
                      : () async {
                          setSheetState(() {
                            downloading = true;
                            errorMsg = null;
                          });
                          try {
                            await ref
                                .read(appUpdateServiceProvider)
                                .downloadAndInstall(update.apkUrl);
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                            }
                          } catch (e) {
                            setSheetState(() {
                              downloading = false;
                              errorMsg = 'Gagal mengunduh update: $e';
                            });
                          }
                        },
                  child: downloading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.paper,
                          ),
                        )
                      : const Text('Unduh & Install'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModePill({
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

class _MiniKpi extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _MiniKpi({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: Container(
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
      ),
    );
  }
}

class _EmptyHomeSheet extends StatelessWidget {
  final NotificationBridge? bridge;

  const _EmptyHomeSheet({this.bridge});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.sageTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  AppIcons.inbox,
                  size: 28,
                  color: AppColors.sageInk,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Belum ada transaksi',
              textAlign: TextAlign.center,
              style: AppTextStyles.screenTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Aktifkan akses notifikasi, atau catat pengeluaran pertamamu secara manual.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.charcoal,
                  foregroundColor: AppColors.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                ),
                onPressed: () async {
                  try {
                    await (bridge ?? NotificationBridge())
                        .openNotificationAccessSettings();
                  } catch (_) {}
                },
                child: const Text('Buka Pengaturan Notifikasi'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 48,
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.soft,
                  foregroundColor: AppColors.ink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                ),
                onPressed: () =>
                    AppRoutes.pushSlide(context, const ManualEntryScreen()),
                child: const Text('Catat manual'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdownSheet extends StatelessWidget {
  final DateTime month;
  final List<Transaction> monthTx;
  final List<Category> categories;
  final int totalOut;
  final bool showExpenseMode;
  final int badgeAmount;
  final VoidCallback onSeeAll;

  const _CategoryBreakdownSheet({
    required this.month,
    required this.monthTx,
    required this.categories,
    required this.totalOut,
    required this.showExpenseMode,
    required this.badgeAmount,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final spendByCat = <int, int>{};
    for (final tx in monthTx) {
      if (tx.direction == 'out' && tx.categoryId != null) {
        spendByCat[tx.categoryId!] = (spendByCat[tx.categoryId!] ?? 0) + tx.amount;
      }
    }

    final sortedCats = List<Category>.from(categories)
      ..sort(
        (a, b) => (spendByCat[b.id] ?? 0).compareTo(spendByCat[a.id] ?? 0),
      );
    final displayCats = sortedCats.take(4).toList();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        SpendingTrendCard(
          month: month,
          monthTx: monthTx,
          showExpenseMode: showExpenseMode,
          badgeAmount: badgeAmount,
          onTapCard: () => AppRoutes.pushSlide(
            context,
            const MonthlyTrendDetailScreen(),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Kategori terbesar', style: AppTextStyles.sectionTitle),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.sageInk,
                minimumSize: const Size(44, 36),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: const Text('Lihat semua'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (displayCats.isEmpty)
          const Text('Belum ada kategori', style: AppTextStyles.body)
        else
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayCats.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 1.45,
            ),
            itemBuilder: (_, index) {
              final cat = displayCats[index];
              final amount = spendByCat[cat.id] ?? 0;
              final ratio = totalOut > 0 ? (amount / totalOut).clamp(0.0, 1.0) : 0.0;
              final pct = (ratio * 100).round();

              return InkWell(
                onTap: () => AppRoutes.pushSlide(
                  context,
                  CategoryDetailScreen(category: cat),
                ),
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              cat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                          ),
                          Icon(
                            AppIcons.fromName(cat.icon),
                            size: 16,
                            color: AppColors.inkSecondary,
                          ),
                        ],
                      ),
                      Text(
                        formatRupiah(amount),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.sectionTitle,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 4,
                                backgroundColor: AppColors.line,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.sage,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text('$pct%', style: AppTextStyles.navLabel),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.sageTint,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 18, color: AppColors.sageInk),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.sectionTitle.copyWith(fontSize: 14),
                  ),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
