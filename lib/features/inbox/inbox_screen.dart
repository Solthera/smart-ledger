import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../parser/parse_result.dart';
import '../../parser/parser_engine.dart';
import '../../providers.dart';
import '../../services/anomaly_detector.dart';
import '../../shared/app_bottom_sheet.dart';
import '../../shared/app_routes.dart';
import '../../shared/formatters.dart';
import '../manual_entry/manual_entry_screen.dart';

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  final Set<String> _dismissedPackages = {};

  Future<void> _ignore(WidgetRef ref, RawNotification item) async {
    await ref
        .read(rawNotificationRepositoryProvider)
        .updateStatus(item.id, 'ignored');
  }

  Future<void> _openConfirmSheet(
    BuildContext context,
    WidgetRef ref,
    RawNotification item,
  ) async {
    final draft = ParserEngine.tryBestEffortDraft(
      RawNotificationInput(
        packageName: item.packageName,
        title: item.title,
        body: item.body,
        timestamp: item.receivedAt,
      ),
    );
    final appName = ParserEngine.appDisplayName(item.packageName);
    final monogram = ParserEngine.appMonogram(item.packageName);
    final merchantTitle =
        draft?.merchant ?? (item.title.isNotEmpty ? item.title : appName);
    final suggestedCategoryId = await ref
        .read(categoryRuleServiceProvider)
        .matchCategoryId(
          merchant: draft?.merchant ?? merchantTitle,
          sourceText: item.body.isNotEmpty ? item.body : item.title,
        );
    final suggestedWalletId = await ref
        .read(walletMapperServiceProvider)
        .matchWalletId(
          packageName: item.packageName,
          title: item.title,
          sourceText: item.body,
        );
    final categories = ref.read(categoriesStreamProvider).valueOrNull ?? [];
    final wallets = ref.read(walletsStreamProvider).valueOrNull ?? [];
    final suggestedCategoryName = categories
            .where((c) => c.id == suggestedCategoryId)
            .firstOrNull
            ?.name ??
        'Lainnya';
    final suggestedWalletName = wallets
            .where((w) => w.id == suggestedWalletId)
            .firstOrNull
            ?.name ??
        'Tunai (Cash)';
    if (!context.mounted) return;

    var selectedDirection = draft?.direction ?? 'out';

    showAppBottomSheet<void>(
      context,
      builder: (sheetContext) => StatefulBuilder(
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
                    const Expanded(
                      child: Text(
                        'Konfirmasi transaksi',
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
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          key: const Key('inbox_confirm_dir_out'),
                          onTap: () =>
                              setSheetState(() => selectedDirection = 'out'),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: Container(
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selectedDirection == 'out'
                                  ? AppColors.charcoal
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              'Pengeluaran',
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: selectedDirection == 'out'
                                    ? AppColors.paper
                                    : AppColors.inkSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          key: const Key('inbox_confirm_dir_in'),
                          onTap: () =>
                              setSheetState(() => selectedDirection = 'in'),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: Container(
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selectedDirection == 'in'
                                  ? AppColors.sage
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              'Pemasukan',
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: selectedDirection == 'in'
                                    ? AppColors.paper
                                    : AppColors.inkSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.sageTint,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.input),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              monogram,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.sageInk,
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
                                  merchantTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.sectionTitle.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                                Text(appName, style: AppTextStyles.caption),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            draft != null
                                ? formatRupiah(
                                    draft.amount,
                                    signed: true,
                                    direction: selectedDirection,
                                  )
                                : 'Perlu nominal',
                            style: AppTextStyles.sectionTitle.copyWith(
                              fontSize: 14,
                              color: selectedDirection == 'in'
                                  ? AppColors.sageInk
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(height: 1, color: AppColors.line),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Kategori', style: AppTextStyles.caption),
                          Text(
                            suggestedCategoryName,
                            style: AppTextStyles.sectionTitle.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Dompet', style: AppTextStyles.caption),
                          Text(
                            suggestedWalletName,
                            style: AppTextStyles.sectionTitle.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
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
                    onPressed: () async {
                      Navigator.of(sheetContext).pop();
                      if (draft != null && draft.amount > 0) {
                        await ref
                            .read(transactionRepositoryProvider)
                            .addFromNotification(
                              amount: draft.amount,
                              direction: selectedDirection,
                              occurredAt: item.receivedAt,
                              sourcePackage: item.packageName,
                              sourceText:
                                  item.body.isNotEmpty ? item.body : item.title,
                              rawNotificationId: item.id,
                              parserUsed: 'manual',
                              merchant: draft.merchant,
                              categoryId: suggestedCategoryId,
                              walletId: suggestedWalletId,
                            );
                        await ref
                            .read(rawNotificationRepositoryProvider)
                            .updateStatus(item.id, 'parsed');
                      } else {
                        if (!context.mounted) return;
                        await AppRoutes.pushSlide(
                          context,
                          ManualEntryScreen(
                            initialOccurredAt: item.receivedAt,
                            initialMerchant: merchantTitle,
                            initialCategoryId: suggestedCategoryId,
                            rawNotificationId: item.id,
                            sourcePackage: item.packageName,
                            sourceText:
                                item.body.isNotEmpty ? item.body : item.title,
                          ),
                        );
                      }
                    },
                    child: const Text('Simpan ke Riwayat'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 46,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.soft,
                    foregroundColor: AppColors.inkSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    AppRoutes.pushSlide(
                      context,
                      ManualEntryScreen(
                        initialAmount: draft?.amount,
                        initialDirection: selectedDirection,
                        initialMerchant: merchantTitle,
                        initialCategoryId: suggestedCategoryId,
                        initialOccurredAt: item.receivedAt,
                        rawNotificationId: item.id,
                        sourcePackage: item.packageName,
                        sourceText:
                            item.body.isNotEmpty ? item.body : item.title,
                      ),
                    );
                  },
                  child: const Text('Edit detail dulu'),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncItems = ref.watch(needsReviewNotificationsProvider);
    final allRaw = ref.watch(rawNotificationsStreamProvider).valueOrNull ?? [];
    final anomalies = AnomalyDetector.detect(allRaw)
        .where((a) => !_dismissedPackages.contains(a.packageName))
        .toList();
    final activeAnomaly = anomalies.firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        bottom: false,
        child: asyncItems.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Text('Gagal memuat inbox: $err', style: AppTextStyles.body),
            ),
          ),
          data: (items) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Inbox Review',
                          style: AppTextStyles.screenTitle,
                        ),
                        if (items.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm + 2,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.charcoal,
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              '${items.length}',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.paper,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Konfirmasi notifikasi yang belum terbaca otomatis.',
                      style: AppTextStyles.body,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty && activeAnomaly == null
                    ? const _EmptyInbox()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          0,
                          AppSpacing.xl,
                          AppSpacing.xxl,
                        ),
                        itemCount:
                            items.length + (activeAnomaly != null ? 1 : 0),
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (_, index) {
                          if (activeAnomaly != null && index == 0) {
                            return _AnomalyBanner(
                              anomaly: activeAnomaly,
                              onCopySamples: () async {
                                await Clipboard.setData(
                                  ClipboardData(
                                    text: activeAnomaly.sampleTexts.join('\n'),
                                  ),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Contoh teks disalin'),
                                    ),
                                  );
                                }
                              },
                              onDismiss: () => setState(
                                () => _dismissedPackages.add(
                                  activeAnomaly.packageName,
                                ),
                              ),
                            );
                          }
                          final item =
                              items[activeAnomaly != null ? index - 1 : index];
                          return _InboxCard(
                            item: item,
                            onConfirm: () =>
                                _openConfirmSheet(context, ref, item),
                            onIgnore: () => _ignore(ref, item),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnomalyBanner extends StatelessWidget {
  final ParserAnomaly anomaly;
  final VoidCallback onCopySamples;
  final VoidCallback onDismiss;

  const _AnomalyBanner({
    required this.anomaly,
    required this.onCopySamples,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final appName = ParserEngine.appDisplayName(anomaly.packageName);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.warningTint,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Notifikasi $appName mungkin berubah formatnya',
            style: AppTextStyles.sectionTitle.copyWith(
              color: AppColors.warning,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${anomaly.failedCount} notifikasi gagal dibaca dalam 7 hari terakhir. Cek parser atau kirim contoh teks ke pengembang.',
            style: AppTextStyles.body.copyWith(color: AppColors.warning),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 40,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.warning,
                      foregroundColor: AppColors.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),
                    ),
                    onPressed: onCopySamples,
                    child: const Text('Kirim contoh teks'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.paper.withValues(alpha: 0.7),
                      foregroundColor: AppColors.warning,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),
                    ),
                    onPressed: onDismiss,
                    child: const Text('Nanti saja'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InboxCard extends StatelessWidget {
  final RawNotification item;
  final VoidCallback onConfirm;
  final VoidCallback onIgnore;

  const _InboxCard({
    required this.item,
    required this.onConfirm,
    required this.onIgnore,
  });

  @override
  Widget build(BuildContext context) {
    final appName = ParserEngine.appDisplayName(item.packageName);
    final monogram = ParserEngine.appMonogram(item.packageName);
    final quote = item.body.isNotEmpty ? item.body : item.title;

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
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.sageTint,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                alignment: Alignment.center,
                child: Text(
                  monogram,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.sageInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sectionTitle.copyWith(fontSize: 14),
                ),
              ),
              Text(formatDayTime(item.receivedAt), style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
            child: Text(quote, style: AppTextStyles.body),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.charcoal,
                      foregroundColor: AppColors.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),
                    ),
                    onPressed: onConfirm,
                    child: const Text('Konfirmasi'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.soft,
                      foregroundColor: AppColors.inkSecondary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),
                    ),
                    onPressed: onIgnore,
                    child: const Text('Abaikan'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox();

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
                AppIcons.inbox,
                size: 28,
                color: AppColors.sageInk,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Semua notifikasi sudah ditinjau',
              textAlign: TextAlign.center,
              style: AppTextStyles.screenTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Notifikasi yang gagal dibaca otomatis akan muncul di sini.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
          ],
        ),
      ),
    );
  }
}
