import 'dart:io';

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
import '../manual_entry/manual_entry_screen.dart';

class DetailScreen extends ConsumerWidget {
  final int transactionId;

  const DetailScreen({super.key, required this.transactionId});

  String _monogram(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'TX';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _openAttachmentViewer(
    BuildContext context,
    String filePath,
  ) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup foto lampiran',
      barrierColor: AppColors.charcoal.withValues(alpha: 0.92),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, _, _) => SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => Navigator.of(dialogContext).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox.expand(),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xxl,
                  ),
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: Image.file(
                        File(filePath),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: AppSpacing.md,
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.charcoal.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        'Lampiran foto',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.paper,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      key: const Key('attachment_viewer_close'),
                      onTap: () => Navigator.of(dialogContext).pop(),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.charcoal.withValues(alpha: 0.72),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.paper.withValues(alpha: 0.25),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          AppIcons.close,
                          size: 20,
                          color: AppColors.paper,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Transaction tx,
  ) async {
    final confirmed = await showAppCenterDialog<bool>(
      context,
      builder: (dialogContext) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.dangerTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                AppIcons.trash2,
                color: AppColors.danger,
                size: 24,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Hapus transaksi ini?',
              textAlign: TextAlign.center,
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${tx.merchant ?? 'Transaksi'} (${formatRupiah(tx.amount, signed: true, direction: tx.direction)}) akan dihapus permanen dari riwayat.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.soft,
                        foregroundColor: AppColors.inkSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                        ),
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: const Text('Batal'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.paper,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                        ),
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: const Text('Hapus'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      await ref.read(transactionRepositoryProvider).deleteById(tx.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final tx = transactions.where((t) => t.id == transactionId).firstOrNull;

    if (tx == null) {
      return Scaffold(
        backgroundColor: AppColors.paper,
        appBar: AppBar(title: const Text('Detail transaksi')),
        body: const Center(child: Text('Transaksi tidak ditemukan')),
      );
    }

    final catName =
        categories.where((c) => c.id == tx.categoryId).firstOrNull?.name ??
        'Lainnya';
    final walletName =
        wallets.where((w) => w.id == tx.walletId).firstOrNull?.name ??
        'Tunai (Cash)';
    final title = tx.merchant?.trim().isNotEmpty == true
        ? tx.merchant!.trim()
        : 'Transaksi';
    final sourceLabel = tx.parserUsed == 'ocr'
        ? 'Foto struk'
        : tx.sourcePackage != null && tx.sourcePackage!.isNotEmpty
            ? 'Notifikasi (${tx.sourcePackage})'
            : 'Input manual';

    return SageHeroScaffold(
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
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
                const Expanded(
                  child: Text(
                    'Detail transaksi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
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
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              alignment: Alignment.center,
              child: Text(
                _monogram(title),
                style: AppTextStyles.sectionTitle,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              formatRupiah(tx.amount, signed: true, direction: tx.direction),
              style: AppTextStyles.heroAmount.copyWith(color: AppColors.paper),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$title · $catName',
              style: AppTextStyles.body.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
      sheetBody: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    children: [
                      _DetailRow(label: 'Sumber', value: sourceLabel),
                      const Divider(height: 1, color: AppColors.line),
                      _DetailRow(
                        label: 'Waktu',
                        value: formatDayTime(tx.occurredAt),
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      _DetailRow(label: 'Dompet', value: walletName),
                      const Divider(height: 1, color: AppColors.line),
                      _DetailRow(
                        label: 'Catatan',
                        value: tx.note?.trim().isNotEmpty == true
                            ? tx.note!.trim()
                            : '-',
                      ),
                    ],
                  ),
                ),
                if (tx.sourceText != null && tx.sourceText!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Teks notifikasi asli',
                          style: AppTextStyles.sectionTitle.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(tx.sourceText!, style: AppTextStyles.body),
                      ],
                    ),
                  ),
                ],
                if (tx.attachmentPath != null &&
                    tx.attachmentPath!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Lampiran struk',
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 13,
                              ),
                            ),
                            if (File(tx.attachmentPath!).existsSync())
                              Text(
                                'Ketuk untuk lihat penuh',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.sageInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (File(tx.attachmentPath!).existsSync())
                          InkWell(
                            key: const Key('detail_attachment_preview'),
                            onTap: () => _openAttachmentViewer(
                              context,
                              tx.attachmentPath!,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.input),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.input,
                              ),
                              child: Image.file(
                                File(tx.attachmentPath!),
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                        else
                          Text(
                            tx.attachmentPath!,
                            style: AppTextStyles.caption,
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.charcoal,
                          foregroundColor: AppColors.paper,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                        ),
                        onPressed: () => AppRoutes.pushSlide(
                          context,
                          ManualEntryScreen(editId: tx.id),
                        ),
                        child: const Text(
                          'Edit transaksi',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.dangerTint,
                          foregroundColor: AppColors.danger,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                        ),
                        onPressed: () => _confirmDelete(context, ref, tx),
                        child: const Text(
                          'Hapus transaksi',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.sectionTitle.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
