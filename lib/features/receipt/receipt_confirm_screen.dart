import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../providers.dart';
import '../../shared/category_picker_sheet.dart';
import '../../shared/formatters.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../../shared/wallet_picker_sheet.dart';

class ReceiptConfirmScreen extends ConsumerStatefulWidget {
  final String attachmentPath;
  final int? initialAmount;
  final String? initialMerchant;
  final DateTime? initialDate;
  final int? initialCategoryId;
  final double confidence;
  final String rawText;

  const ReceiptConfirmScreen({
    super.key,
    required this.attachmentPath,
    this.initialAmount,
    this.initialMerchant,
    this.initialDate,
    this.initialCategoryId,
    required this.confidence,
    required this.rawText,
  });

  @override
  ConsumerState<ReceiptConfirmScreen> createState() =>
      _ReceiptConfirmScreenState();
}

class _ReceiptConfirmScreenState extends ConsumerState<ReceiptConfirmScreen> {
  late final TextEditingController _amountController = TextEditingController(
    text: widget.initialAmount != null && widget.initialAmount! > 0
        ? widget.initialAmount.toString()
        : '',
  );
  late final TextEditingController _merchantController = TextEditingController(
    text: widget.initialMerchant ?? '',
  );

  late DateTime _date = widget.initialDate ?? DateTime.now();
  late int? _categoryId = widget.initialCategoryId;
  int? _walletId;
  bool _saving = false;

  int get _parsedAmount => int.tryParse(_amountController.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    super.dispose();
  }

  Future<void> _editMerchant() async {
    final controller = TextEditingController(text: _merchantController.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama merchant'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Contoh: Indomaret'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (updated != null && mounted) {
      setState(() => _merchantController.text = updated);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day, 12));
    }
  }

  Future<void> _save(int? resolvedWalletId) async {
    if (_parsedAmount <= 0 || _saving) return;
    setState(() => _saving = true);
    final merchant = _merchantController.text.trim();
    await ref.read(transactionRepositoryProvider).addFromReceipt(
          amount: _parsedAmount,
          direction: 'out',
          occurredAt: _date,
          attachmentPath: widget.attachmentPath,
          merchant: merchant.isEmpty ? null : merchant,
          categoryId: _categoryId,
          walletId: resolvedWalletId,
          confidence: widget.confidence,
          sourceText: widget.rawText,
        );
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final defaultWallet =
        wallets.where((w) => w.isDefault).firstOrNull ?? wallets.firstOrNull;
    final activeWalletId = _walletId ?? defaultWallet?.id;
    final walletName =
        wallets.where((w) => w.id == activeWalletId).firstOrNull?.name ??
        'Tunai (Cash)';
    final catName =
        categories.where((c) => c.id == _categoryId).firstOrNull?.name ??
        'Lainnya';
    final pct = (widget.confidence * 100).round().clamp(1, 100);
    final formattedHero = formatRupiah(_parsedAmount);
    final fileExists =
        widget.attachmentPath.isNotEmpty && File(widget.attachmentPath).existsSync();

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
                    'Periksa hasil',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.paper,
                    minimumSize: const Size(44, 44),
                  ),
                  child: const Text('Ulangi'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Total dibaca dari struk',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              formattedHero,
              style: AppTextStyles.heroAmount.copyWith(color: AppColors.paper),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: 180,
              child: TextField(
                key: const Key('receipt_amount_input'),
                controller: _amountController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: AppTextStyles.sectionTitle.copyWith(
                  color: AppColors.paper,
                ),
                decoration: InputDecoration(
                  hintText: 'Ubah nominal',
                  hintStyle: TextStyle(
                    color: AppColors.paper.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: AppColors.paper.withValues(alpha: 0.16),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: AppColors.warningTint,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.warningBorder),
              ),
              child: Text(
                'Kepercayaan $pct%',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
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
                      _ReceiptFieldRow(
                        label: 'Merchant',
                        value: _merchantController.text.trim().isNotEmpty
                            ? _merchantController.text.trim()
                            : 'Isi merchant',
                        onTap: _editMerchant,
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      _ReceiptFieldRow(
                        label: 'Tanggal',
                        value: formatShortDate(_date),
                        onTap: _pickDate,
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      _ReceiptFieldRow(
                        label: 'Kategori',
                        value: catName,
                        onTap: () async {
                          if (categories.isEmpty) return;
                          final picked = await showCategoryPickerSheet(
                            context,
                            categories: categories,
                            initialCategoryId: _categoryId,
                          );
                          if (picked != null && mounted) {
                            setState(() => _categoryId = picked);
                          }
                        },
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      _ReceiptFieldRow(
                        label: 'Dompet',
                        value: walletName,
                        onTap: () async {
                          final picked = await showWalletPickerSheet(
                            context,
                            initialWalletId: activeWalletId,
                          );
                          if (picked != null && mounted) {
                            setState(() => _walletId = picked);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.sageTint,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                  ),
                  child: Row(
                    children: [
                      if (fileExists) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(widget.attachmentPath),
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                      ],
                      Expanded(
                        child: Text(
                          'Struk disimpan sebagai lampiran transaksi.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.sageInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  key: const Key('receipt_save_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.charcoal,
                    foregroundColor: AppColors.paper,
                    disabledBackgroundColor: AppColors.line,
                    disabledForegroundColor: AppColors.inkMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  ),
                  onPressed: _parsedAmount > 0 && !_saving
                      ? () => _save(activeWalletId)
                      : null,
                  child: Text('Simpan · $formattedHero'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptFieldRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _ReceiptFieldRow({
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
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
              if (onTap != null) ...[
                const SizedBox(width: 6),
                const Icon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: AppColors.inkMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
