import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../providers.dart';
import '../../shared/formatters.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../../shared/wallet_picker_sheet.dart';
import '../categories/category_form_sheet.dart';

class ManualEntryScreen extends ConsumerStatefulWidget {
  final int? editId;
  final int? initialAmount;
  final String? initialDirection;
  final String? initialMerchant;
  final int? initialCategoryId;
  final int? initialWalletId;
  final DateTime? initialOccurredAt;
  final int? rawNotificationId;
  final String? sourcePackage;
  final String? sourceText;

  const ManualEntryScreen({
    super.key,
    this.editId,
    this.initialAmount,
    this.initialDirection,
    this.initialMerchant,
    this.initialCategoryId,
    this.initialWalletId,
    this.initialOccurredAt,
    this.rawNotificationId,
    this.sourcePackage,
    this.sourceText,
  });

  @override
  ConsumerState<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends ConsumerState<ManualEntryScreen> {
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();

  String _direction = 'out';
  int? _categoryId;
  int? _walletId;
  DateTime _occurredAt = DateTime.now();
  bool _saving = false;
  bool _loadingEdit = false;

  int get _parsedAmount => int.tryParse(_amountController.text.trim()) ?? 0;
  bool get _isValid => _parsedAmount > 0 && !_saving;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() => setState(() {}));
    if (widget.editId != null) {
      _loadExisting(widget.editId!);
    } else {
      if (widget.initialAmount != null && widget.initialAmount! > 0) {
        _amountController.text = widget.initialAmount.toString();
      }
      if (widget.initialDirection != null) {
        _direction = widget.initialDirection!;
      }
      if (widget.initialMerchant != null) {
        _merchantController.text = widget.initialMerchant!;
      }
      if (widget.initialCategoryId != null) {
        _categoryId = widget.initialCategoryId;
      }
      if (widget.initialWalletId != null) {
        _walletId = widget.initialWalletId;
      }
      if (widget.initialOccurredAt != null) {
        _occurredAt = widget.initialOccurredAt!;
      }
    }
  }

  Future<void> _loadExisting(int id) async {
    setState(() => _loadingEdit = true);
    final tx = await ref.read(transactionRepositoryProvider).findById(id);
    if (!mounted) return;
    if (tx != null) {
      _amountController.text = tx.amount.toString();
      _merchantController.text = tx.merchant ?? '';
      _noteController.text = tx.note ?? '';
      setState(() {
        _direction = tx.direction;
        _categoryId = tx.categoryId;
        _walletId = tx.walletId;
        _occurredAt = tx.occurredAt;
        _loadingEdit = false;
      });
    } else {
      setState(() => _loadingEdit = false);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _occurredAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _occurredAt.hour,
          _occurredAt.minute,
        );
      });
    }
  }

  Future<void> _pickWallet(int? currentId) async {
    final picked = await showWalletPickerSheet(
      context,
      initialWalletId: currentId,
    );
    if (picked != null && mounted) {
      setState(() => _walletId = picked);
    }
  }

  Future<void> _submit(int? resolvedWalletId) async {
    if (!_isValid) return;
    setState(() => _saving = true);
    final repo = ref.read(transactionRepositoryProvider);
    final merchant = _merchantController.text.trim();
    final note = _noteController.text.trim();

    if (widget.editId != null) {
      await repo.update(
        widget.editId!,
        amount: _parsedAmount,
        direction: _direction,
        categoryId: _categoryId,
        walletId: resolvedWalletId,
        occurredAt: _occurredAt,
        merchant: merchant.isEmpty ? null : merchant,
        note: note.isEmpty ? null : note,
      );
    } else if (widget.rawNotificationId != null) {
      await repo.addFromNotification(
        amount: _parsedAmount,
        direction: _direction,
        occurredAt: _occurredAt,
        sourcePackage: widget.sourcePackage ?? '',
        sourceText: widget.sourceText ?? '',
        rawNotificationId: widget.rawNotificationId!,
        parserUsed: 'manual',
        categoryId: _categoryId,
        walletId: resolvedWalletId,
        merchant: merchant.isEmpty ? null : merchant,
        note: note.isEmpty ? null : note,
      );
      await ref
          .read(rawNotificationRepositoryProvider)
          .updateStatus(widget.rawNotificationId!, 'parsed');
    } else {
      await repo.addManual(
        amount: _parsedAmount,
        direction: _direction,
        categoryId: _categoryId,
        walletId: resolvedWalletId,
        occurredAt: _occurredAt,
        merchant: merchant.isEmpty ? null : merchant,
        note: note.isEmpty ? null : note,
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final allCategories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final categories = allCategories
        .where((c) => c.type == _direction)
        .toList();
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final defaultWallet =
        wallets.where((w) => w.isDefault).firstOrNull ?? wallets.firstOrNull;
    final activeWalletId = _walletId ?? defaultWallet?.id;
    final activeWalletName =
        wallets.where((w) => w.id == activeWalletId).firstOrNull?.name ??
        'Tunai (Cash)';

    final isEdit = widget.editId != null;
    final isExpense = _direction == 'out';
    final formattedHero = formatRupiah(_parsedAmount);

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
                      Text('Batal'),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    isEdit ? 'Edit transaksi' : 'Catat manual',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                const SizedBox(width: 64),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.paper.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                children: [
                  _DirectionPill(
                    key: const Key('manual_toggle_out'),
                    label: 'Pengeluaran',
                    selected: isExpense,
                    onTap: () {
                      if (_direction != 'out') {
                        setState(() {
                          _direction = 'out';
                          _categoryId = null;
                        });
                      }
                    },
                  ),
                  _DirectionPill(
                    key: const Key('manual_toggle_in'),
                    label: 'Pemasukan',
                    selected: !isExpense,
                    onTap: () {
                      if (_direction != 'in') {
                        setState(() {
                          _direction = 'in';
                          _categoryId = null;
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isExpense ? 'Nominal pengeluaran' : 'Nominal pemasukan',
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
              width: 200,
              child: TextField(
                key: const Key('manual_amount_input'),
                controller: _amountController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: AppTextStyles.sectionTitle.copyWith(
                  color: AppColors.paper,
                ),
                cursorColor: AppColors.paper,
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: TextStyle(
                    color: AppColors.paper.withValues(alpha: 0.6),
                  ),
                  filled: true,
                  fillColor: AppColors.paper.withValues(alpha: 0.16),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    borderSide: BorderSide(
                      color: AppColors.paper.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      sheetBody: _loadingEdit
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Kategori',
                              style: AppTextStyles.sectionTitle,
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                final createdId = await showCategoryFormSheet(
                                  context,
                                  initialType: _direction,
                                );
                                if (createdId != null && mounted) {
                                  setState(() => _categoryId = createdId);
                                }
                              },
                              icon: const Icon(AppIcons.plus, size: 14),
                              label: const Text('Tambah'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.sageInk,
                                minimumSize: const Size(44, 34),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (categories.isNotEmpty)
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: categories.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: AppSpacing.sm,
                                  crossAxisSpacing: AppSpacing.sm,
                                  childAspectRatio: 1.25,
                                ),
                            itemBuilder: (_, index) {
                              final cat = categories[index];
                              final selected = _categoryId == cat.id;
                              return InkWell(
                                onTap: () =>
                                    setState(() => _categoryId = cat.id),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                    vertical: AppSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.sageTint
                                        : AppColors.soft,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.card,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.sage
                                          : AppColors.line,
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        AppIcons.fromName(cat.icon),
                                        size: 20,
                                        color: selected
                                            ? AppColors.sageInk
                                            : AppColors.inkSecondary,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        cat.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.caption.copyWith(
                                          color: selected
                                              ? AppColors.sageInk
                                              : AppColors.inkSecondary,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickDate,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.input,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.soft,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.input,
                                    ),
                                    border: Border.all(color: AppColors.line),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Tanggal',
                                        style: AppTextStyles.caption,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formatShortDate(_occurredAt),
                                        style: AppTextStyles.sectionTitle
                                            .copyWith(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: InkWell(
                                key: const Key('manual_wallet_picker'),
                                onTap: () => _pickWallet(activeWalletId),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.input,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.soft,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.input,
                                    ),
                                    border: Border.all(color: AppColors.line),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Dompet',
                                        style: AppTextStyles.caption,
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              activeWalletName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.sectionTitle
                                                  .copyWith(fontSize: 13),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            AppIcons.chevronDown,
                                            size: 14,
                                            color: AppColors.inkSecondary,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          key: const Key('manual_merchant_input'),
                          controller: _merchantController,
                          decoration: InputDecoration(
                            labelText: isExpense
                                ? 'Merchant / Nama transaksi'
                                : 'Sumber pemasukan',
                            hintText: isExpense
                                ? 'Contoh: Kopi Kenangan (opsional)'
                                : 'Contoh: Gaji / Uang tunai (opsional)',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          key: const Key('manual_note_input'),
                          controller: _noteController,
                          decoration: const InputDecoration(
                            labelText: 'Catatan',
                            hintText: 'Tulis catatan (opsional)',
                          ),
                        ),
                      ],
                    ),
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
                        key: const Key('manual_submit_button'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.charcoal,
                          foregroundColor: AppColors.paper,
                          disabledBackgroundColor: AppColors.line,
                          disabledForegroundColor: AppColors.inkMuted,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                          textStyle: AppTextStyles.sectionTitle.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: _isValid
                            ? () => _submit(activeWalletId)
                            : null,
                        child: Text(
                          isExpense
                              ? 'Simpan pengeluaran · $formattedHero'
                              : 'Simpan pemasukan · $formattedHero',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _DirectionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DirectionPill({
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
        child: Container(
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
