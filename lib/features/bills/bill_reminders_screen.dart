import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../shared/app_bottom_sheet.dart';
import '../../shared/formatters.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../categories/category_form_sheet.dart';

const billTypes = <(String key, String label)>[
  ('subscription', 'Subscription'),
  ('shopping', 'Shopping'),
  ('utilitas', 'Utilitas'),
  ('cicilan', 'Cicilan'),
];

String billTypeLabel(String key, [List<Category>? billCategories]) {
  if (billCategories != null) {
    for (final c in billCategories) {
      if (c.name.toLowerCase() == key.toLowerCase()) return c.name;
    }
  }
  for (final (k, label) in billTypes) {
    if (k == key) return label;
  }
  if (key.isEmpty) return 'Utilitas';
  return key[0].toUpperCase() + key.substring(1);
}

const _tenorOptions = <(int? months, String label)>[
  (null, 'Rutin bulanan'),
  (1, '1 bulan (sekali)'),
  (3, '3 bulan'),
  (6, '6 bulan'),
  (12, '12 bulan'),
  (24, '24 bulan'),
];

class BillRemindersScreen extends ConsumerWidget {
  const BillRemindersScreen({super.key});

  void _openAddOrEditSheet(
    BuildContext context,
    WidgetRef ref, {
    BillReminder? existing,
  }) {
    showAppBottomSheet<void>(
      context,
      builder: (sheetContext) => _AddBillSheet(
        existing: existing,
        onSave: (title, billType, amount, dueDate, tenorMonths, frequency) async {
          final repo = ref.read(billReminderRepositoryProvider);
          final notifier = ref.read(billNotificationServiceProvider);
          int billId;
          if (existing != null) {
            await repo.update(
              existing.id,
              title: title,
              billType: billType,
              amount: amount,
              tenorMonths: tenorMonths,
              clearTenor: tenorMonths == null,
              dueDate: dueDate,
              frequency: frequency,
            );
            billId = existing.id;
          } else {
            billId = await repo.add(
              title: title,
              billType: billType,
              amount: amount,
              tenorMonths: tenorMonths,
              dueDate: dueDate,
              frequency: frequency,
            );
          }
          unawaited(
            notifier.requestPermission().then(
              (_) => notifier.scheduleBill(
                billId: billId,
                title: title,
                amount: amount,
                dueDate: dueDate,
              ),
            ),
          );
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
        },
      ),
    );
  }

  Future<void> _markPaid(WidgetRef ref, BillReminder bill) async {
    final cats = ref.read(categoriesStreamProvider).valueOrNull ?? [];
    final tagihanId = cats
        .where((c) => c.type == 'out' && c.name == 'Tagihan')
        .firstOrNull
        ?.id;
    final tenorNote = (bill.tenorMonths != null && bill.tenorMonths! > 1)
        ? 'Pembayaran cicilan ${bill.paidMonths + 1}/${bill.tenorMonths}'
        : 'Pembayaran tagihan (${billTypeLabel(bill.billType)})';
    await ref.read(transactionRepositoryProvider).addManual(
          amount: bill.amount,
          direction: 'out',
          merchant: bill.title,
          categoryId: tagihanId,
          occurredAt: DateTime.now(),
          note: tenorNote,
        );
    await ref.read(billReminderRepositoryProvider).markPaid(bill.id);
    unawaited(ref.read(billNotificationServiceProvider).cancelBill(bill.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncBills = ref.watch(unpaidBillsStreamProvider);
    final allCats = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final billCats = allCats.where((c) => c.type == 'bill').toList();
    final bills = asyncBills.valueOrNull ?? [];
    final totalDue = bills.fold<int>(0, (sum, b) => sum + b.amount);
    final totalTenor = bills.fold<int>(0, (sum, b) {
      final t = b.tenorMonths;
      if (t != null && t > 1) return sum + (b.amount * t);
      return sum;
    });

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
                    'Pengingat',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                InkWell(
                  key: const Key('bills_add_button'),
                  onTap: () => _openAddOrEditSheet(context, ref),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.paper.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.plus,
                          size: 14,
                          color: AppColors.paper,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Tambah',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.paper,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Total tagihan dekat',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              formatRupiah(totalDue),
              style: AppTextStyles.heroAmount.copyWith(color: AppColors.paper),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              totalTenor > 0
                  ? '${bills.length} tagihan aktif · Total tenor ${formatRupiah(totalTenor)}'
                  : '${bills.length} tagihan aktif',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.paper.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
      sheetBody: asyncBills.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text('Gagal memuat tagihan: $err', style: AppTextStyles.body),
        ),
        data: (items) {
          if (items.isEmpty) {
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
                        AppIcons.bell,
                        size: 28,
                        color: AppColors.sageInk,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Text(
                      'Belum ada pengingat tagihan',
                      style: AppTextStyles.screenTitle,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Text(
                      'Tambahkan tagihan rutin atau cicilan tenor, atau tunggu deteksi otomatis dari notifikasi.',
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
                        onPressed: () => _openAddOrEditSheet(context, ref),
                        child: const Text('Tambah pengingat'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.xl),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, index) {
              final bill = items[index];
              final daysLeft = bill.dueDate.difference(DateTime.now()).inDays;
              final isUrgent = daysLeft <= 7;
              final countdownText = daysLeft < 0
                  ? 'Terlambat ${daysLeft.abs()} hari'
                  : daysLeft == 0
                      ? 'Hari ini'
                      : '$daysLeft hari lagi';
              final hasTenor =
                  bill.tenorMonths != null && bill.tenorMonths! > 1;
              final tenorTotal = hasTenor ? bill.amount * bill.tenorMonths! : 0;
              final isShoppingOrCicilan =
                  bill.billType == 'shopping' || bill.billType == 'cicilan';

              return Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.sm,
                            runSpacing: 4,
                            children: [
                              Text(
                                bill.title,
                                style: AppTextStyles.sectionTitle,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isShoppingOrCicilan
                                      ? AppColors.warningTint
                                      : AppColors.sageTint,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: isShoppingOrCicilan
                                      ? Border.all(
                                          color: AppColors.warningBorder,
                                        )
                                      : null,
                                ),
                                child: Text(
                                  billTypeLabel(bill.billType, billCats),
                                  style: AppTextStyles.navLabel.copyWith(
                                    color: isShoppingOrCicilan
                                        ? AppColors.warning
                                        : AppColors.sageInk,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isUrgent
                                ? AppColors.warningTint
                                : AppColors.paper,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: isUrgent
                                  ? AppColors.warningBorder
                                  : AppColors.line,
                            ),
                          ),
                          child: Text(
                            countdownText,
                            style: AppTextStyles.navLabel.copyWith(
                              color: isUrgent
                                  ? AppColors.warning
                                  : AppColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      hasTenor
                          ? '${formatRupiah(bill.amount)} / bln'
                          : formatRupiah(bill.amount),
                      style: AppTextStyles.screenTitle,
                    ),
                    if (hasTenor) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sageTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Tenor ${bill.tenorMonths} bulan (${bill.paidMonths + 1}/${bill.tenorMonths})',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.sageInk,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Total ${formatRupiah(tenorTotal)}',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.sageInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Jatuh tempo ${formatShortDate(bill.dueDate)}',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 44,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.charcoal,
                                foregroundColor: AppColors.paper,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.input,
                                  ),
                                ),
                              ),
                              onPressed: () => _markPaid(ref, bill),
                              child: const Text('Tandai lunas'),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: AppColors.paper,
                                foregroundColor: AppColors.inkSecondary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.input,
                                  ),
                                ),
                              ),
                              onPressed: () => _openAddOrEditSheet(
                                context,
                                ref,
                                existing: bill,
                              ),
                              child: const Text('Ubah'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _AddBillSheet extends ConsumerStatefulWidget {
  final BillReminder? existing;
  final Future<void> Function(
    String title,
    String billType,
    int amount,
    DateTime dueDate,
    int? tenorMonths,
    String frequency,
  ) onSave;

  const _AddBillSheet({
    this.existing,
    required this.onSave,
  });

  @override
  ConsumerState<_AddBillSheet> createState() => _AddBillSheetState();
}

class _AddBillSheetState extends ConsumerState<_AddBillSheet> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late final TextEditingController _amountController = TextEditingController(
    text: widget.existing != null ? widget.existing!.amount.toString() : '',
  );
  late String _billType = widget.existing?.billType ?? 'utilitas';
  late DateTime _dueDate =
      widget.existing?.dueDate ?? DateTime.now().add(const Duration(days: 7));
  late int? _tenorMonths = widget.existing?.tenorMonths;
  bool _saving = false;

  int get _parsedAmount => int.tryParse(_amountController.text.trim()) ?? 0;
  bool get _isValid =>
      _titleController.text.trim().isNotEmpty && _parsedAmount > 0 && !_saving;

  String get _tenorLabel {
    for (final (months, label) in _tenorOptions) {
      if (months == _tenorMonths) return label;
    }
    return _tenorMonths != null ? '$_tenorMonths bulan' : 'Rutin bulanan';
  }

  @override
  void initState() {
    super.initState();
    _titleController.addListener(() => setState(() {}));
    _amountController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickBillType(List<Category> billCategories) async {
    final options = billCategories.isNotEmpty
        ? billCategories.map((c) => (c.name.toLowerCase(), c.name, c.icon)).toList()
        : billTypes.map((e) => (e.$1, e.$2, 'bell')).toList();

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      barrierColor: AppColors.overlayScrim,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 380),
        reverseDuration: Duration(milliseconds: 280),
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInCubic,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Pilih jenis tagihan', style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final (key, label, iconSlug) in options)
                      ListTile(
                        key: Key('bill_type_opt_$key'),
                        leading: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _billType == key
                                ? AppColors.sageTint
                                : AppColors.soft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            AppIcons.fromName(iconSlug),
                            size: 16,
                            color: _billType == key
                                ? AppColors.sageInk
                                : AppColors.inkSecondary,
                          ),
                        ),
                        title: Text(label, style: AppTextStyles.body),
                        trailing: _billType == key
                            ? const Icon(AppIcons.check, color: AppColors.sageInk)
                            : null,
                        onTap: () => Navigator.of(ctx).pop(key),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.line),
              ListTile(
                key: const Key('bill_type_add_new'),
                leading: const Icon(AppIcons.plus, color: AppColors.sageInk),
                title: Text(
                  'Tambah kategori tagihan',
                  style: AppTextStyles.sectionTitle.copyWith(
                    fontSize: 14,
                    color: AppColors.sageInk,
                  ),
                ),
                onTap: () => Navigator.of(ctx).pop('__add_new__'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || picked == null) return;
    if (picked == '__add_new__') {
      final createdId = await showCategoryFormSheet(
        context,
        initialType: 'bill',
      );
      if (createdId != null && mounted) {
        final latestCats = ref.read(categoriesStreamProvider).valueOrNull ?? [];
        final created = latestCats.where((c) => c.id == createdId).firstOrNull;
        if (created != null) {
          setState(() => _billType = created.name.toLowerCase());
        }
      }
    } else {
      setState(() => _billType = picked);
    }
  }

  Future<void> _showCustomTenorDialog() async {
    final customMonths = await showDialog<int>(
      context: context,
      builder: (_) => _CustomTenorDialog(initialMonths: _tenorMonths),
    );
    if (customMonths != null && mounted) {
      setState(() => _tenorMonths = customMonths);
    }
  }

  Future<void> _pickTenor() async {
    final isPreset = _tenorOptions.any((opt) => opt.$1 == _tenorMonths);
    final picked = await showModalBottomSheet<int?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      barrierColor: AppColors.overlayScrim,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 380),
        reverseDuration: Duration(milliseconds: 280),
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInCubic,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Pilih tenor (bulan)', style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSpacing.sm),
              for (final (months, label) in _tenorOptions)
                ListTile(
                  title: Text(label, style: AppTextStyles.body),
                  trailing: _tenorMonths == months
                      ? const Icon(AppIcons.check, color: AppColors.sageInk)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(months ?? -1),
                ),
              const Divider(height: 1, color: AppColors.line),
              ListTile(
                key: const Key('tenor_option_custom'),
                leading: const Icon(AppIcons.pencil, size: 18, color: AppColors.sageInk),
                title: Text(
                  !isPreset && _tenorMonths != null
                      ? 'Custom ($_tenorMonths bulan)'
                      : 'Custom (isi jumlah bulan)',
                  style: AppTextStyles.sectionTitle.copyWith(
                    fontSize: 14,
                    color: AppColors.sageInk,
                  ),
                ),
                trailing: !isPreset && _tenorMonths != null
                    ? const Icon(AppIcons.check, color: AppColors.sageInk)
                    : null,
                onTap: () => Navigator.of(ctx).pop(-2),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    if (picked == -2) {
      await _showCustomTenorDialog();
    } else {
      setState(() => _tenorMonths = picked == -1 ? null : picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allCats = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final billCats = allCats.where((c) => c.type == 'bill').toList();
    final hasTenor = _tenorMonths != null && _tenorMonths! > 1;
    final totalTenorAmount = hasTenor ? _parsedAmount * _tenorMonths! : 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.xxl,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
                      widget.existing != null
                          ? 'Ubah pengingat'
                          : 'Tambah pengingat',
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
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
              TextField(
                key: const Key('bill_title_input'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Nama tagihan',
                  hintText: 'Contoh: Cicilan Belanja / Listrik PLN',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              InkWell(
                key: const Key('bill_type_dropdown'),
                onTap: () => _pickBillType(billCats),
                borderRadius: BorderRadius.circular(AppRadius.input),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Jenis tagihan', style: AppTextStyles.caption),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              billTypeLabel(_billType, billCats),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            AppIcons.chevronDown,
                            size: 16,
                            color: AppColors.inkSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('bill_amount_input'),
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Nominal per bulan',
                  hintText: 'Contoh: 500000',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _dueDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null && mounted) {
                          setState(() => _dueDate = picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(AppRadius.input),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.soft,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Jatuh tempo',
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatShortDate(_dueDate),
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: InkWell(
                      key: const Key('bill_tenor_picker'),
                      onTap: _pickTenor,
                      borderRadius: BorderRadius.circular(AppRadius.input),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.soft,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tenor (bulan)',
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _tenorLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.sectionTitle.copyWith(
                                      fontSize: 13,
                                    ),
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
              if (hasTenor && _parsedAmount > 0) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.sageTint,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total ($_tenorMonths × ${formatRupiah(_parsedAmount)})',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.sageInk,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        formatRupiah(totalTenorAmount),
                        style: AppTextStyles.sectionTitle.copyWith(
                          color: AppColors.sageInk,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: FilledButton(
                  key: const Key('bill_save_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.charcoal,
                    foregroundColor: AppColors.paper,
                    disabledBackgroundColor: AppColors.line,
                    disabledForegroundColor: AppColors.inkMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  ),
                  onPressed: _isValid
                      ? () async {
                          setState(() => _saving = true);
                          final freq = _tenorMonths == 1 ? 'once' : 'monthly';
                          await widget.onSave(
                            _titleController.text.trim(),
                            _billType,
                            _parsedAmount,
                            _dueDate,
                            _tenorMonths,
                            freq,
                          );
                        }
                      : null,
                  child: const Text('Simpan pengingat'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomTenorDialog extends StatefulWidget {
  final int? initialMonths;

  const _CustomTenorDialog({this.initialMonths});

  @override
  State<_CustomTenorDialog> createState() => _CustomTenorDialogState();
}

class _CustomTenorDialogState extends State<_CustomTenorDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: (widget.initialMonths != null && widget.initialMonths! > 0)
        ? widget.initialMonths.toString()
        : '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      title: const Text('Tenor custom (bulan)', style: AppTextStyles.sectionTitle),
      content: TextField(
        key: const Key('custom_tenor_input'),
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          labelText: 'Jumlah bulan',
          hintText: 'Contoh: 4, 9, 18, 36',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('custom_tenor_apply'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.charcoal,
            foregroundColor: AppColors.paper,
          ),
          onPressed: () {
            final val = int.tryParse(_controller.text.trim());
            if (val != null && val > 0) {
              Navigator.of(context).pop(val);
            }
          },
          child: const Text('Terapkan'),
        ),
      ],
    );
  }
}
