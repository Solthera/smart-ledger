import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../providers.dart';
import '../../shared/app_bottom_sheet.dart';
import '../../shared/app_routes.dart';
import '../../shared/formatters.dart';
import '../../shared/sage_hero_scaffold.dart';

class ManageWalletsScreen extends ConsumerWidget {
  const ManageWalletsScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Wallet wallet,
  ) async {
    final confirmed = await showAppCenterDialog<bool>(
      context,
      builder: (dialogCtx) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.dangerTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                AppIcons.trash2,
                size: 22,
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Hapus dompet ${wallet.name}?',
              textAlign: TextAlign.center,
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Dompet bersaldo Rp 0 ini akan dihapus permanen dari daftar dompet.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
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
                      onPressed: () => Navigator.of(dialogCtx).pop(false),
                      child: const Text('Batal'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      key: const Key('confirm_delete_wallet_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.paper,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                        ),
                      ),
                      onPressed: () => Navigator.of(dialogCtx).pop(true),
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
    if (confirmed == true) {
      await ref.read(walletRepositoryProvider).deleteIfZeroBalance(wallet.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final balances = WalletRepository.computeBalances(wallets, allTx);
    final totalBalance = balances.values.fold<int>(0, (s, v) => s + v);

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
                    'Kelola dompet',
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
                  key: const Key('wallets_add_top_button'),
                  onTap: () => showWalletFormSheet(context),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 7,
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
                          size: 13,
                          color: AppColors.paper,
                        ),
                        const SizedBox(width: 5),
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
            const SizedBox(height: AppSpacing.md),
            Text(
              '${wallets.length} dompet aktif · Total saldo ${formatRupiah(totalBalance)}',
              style: AppTextStyles.caption.copyWith(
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
                    color: AppColors.paper,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < wallets.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.line),
                        Builder(
                          builder: (_) {
                            final wallet = wallets[i];
                            final bal = balances[wallet.id] ?? 0;
                            final canDelete = bal == 0 && wallets.length > 1;
                            return InkWell(
                              key: Key('wallet_row_${wallet.id}'),
                              onTap: () => showWalletFormSheet(
                                context,
                                existing: wallet,
                                currentBalance: bal,
                                canDelete: canDelete,
                              ),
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
                                        color: bal != 0
                                            ? AppColors.sageTint
                                            : AppColors.soft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        AppIcons.wallet,
                                        size: 18,
                                        color: bal != 0
                                            ? AppColors.sageInk
                                            : AppColors.inkMuted,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            wallet.name,
                                            style: AppTextStyles.sectionTitle
                                                .copyWith(fontSize: 14),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            canDelete
                                                ? 'Saldo Rp 0 (dapat dihapus)'
                                                : 'Saldo ${formatRupiah(bal)}',
                                            style: AppTextStyles.caption
                                                .copyWith(
                                                  color: bal > 0
                                                      ? AppColors.sageInk
                                                      : bal < 0
                                                          ? AppColors.danger
                                                          : AppColors.inkMuted,
                                                  fontWeight: bal != 0
                                                      ? FontWeight.w600
                                                      : FontWeight.w400,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (canDelete)
                                      IconButton(
                                        key: Key('wallet_delete_${wallet.id}'),
                                        onPressed: () =>
                                            _confirmDelete(context, ref, wallet),
                                        icon: const Icon(
                                          AppIcons.trash2,
                                          size: 18,
                                          color: AppColors.danger,
                                        ),
                                      )
                                    else
                                      const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(
                                          AppIcons.pencil,
                                          size: 16,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningTint,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    border: Border.all(color: AppColors.warningBorder),
                  ),
                  child: Text(
                    'Dompet yang masih memiliki saldo tidak dapat dihapus. Kosongkan saldo terlebih dahulu untuk menghapus.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w500,
                    ),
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
                height: 50,
                child: FilledButton(
                  key: const Key('wallets_add_cta'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.charcoal,
                    foregroundColor: AppColors.paper,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  ),
                  onPressed: () => showWalletFormSheet(context),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(AppIcons.plus, size: 16),
                      SizedBox(width: 6),
                      Text('Tambah dompet baru'),
                    ],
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

Future<bool?> showWalletFormSheet(
  BuildContext context, {
  Wallet? existing,
  int currentBalance = 0,
  bool canDelete = false,
}) {
  return showAppBottomSheet<bool>(
    context,
    builder: (_) => _WalletFormSheetBody(
      existing: existing,
      currentBalance: currentBalance,
      canDelete: canDelete,
    ),
  );
}

class _WalletFormSheetBody extends ConsumerStatefulWidget {
  final Wallet? existing;
  final int currentBalance;
  final bool canDelete;

  const _WalletFormSheetBody({
    this.existing,
    required this.currentBalance,
    required this.canDelete,
  });

  @override
  ConsumerState<_WalletFormSheetBody> createState() =>
      _WalletFormSheetBodyState();
}

class _WalletFormSheetBodyState extends ConsumerState<_WalletFormSheetBody> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  bool _saving = false;

  bool get _isEdit => widget.existing != null;
  bool get _isValid => _nameController.text.trim().isNotEmpty && !_saving;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_isValid) return;
    setState(() => _saving = true);
    final repo = ref.read(walletRepositoryProvider);
    if (_isEdit) {
      await repo.update(widget.existing!.id, name: _nameController.text.trim());
    } else {
      await repo.add(_nameController.text.trim());
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    if (!_isEdit || !widget.canDelete) return;
    setState(() => _saving = true);
    final deleted = await ref
        .read(walletRepositoryProvider)
        .deleteIfZeroBalance(widget.existing!.id);
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasBalance = widget.currentBalance != 0;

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
                      _isEdit ? 'Edit dompet' : 'Tambah dompet',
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
                key: const Key('wallet_form_name_input'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama dompet',
                  hintText: 'Contoh: Bank Jago / SeaBank / OVO',
                ),
              ),
              if (_isEdit && hasBalance) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningTint,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    border: Border.all(color: AppColors.warningBorder),
                  ),
                  child: Text(
                    'Dompet ini masih memiliki saldo ${formatRupiah(widget.currentBalance)} sehingga tidak dapat dihapus.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (_isEdit)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: TextButton(
                          key: const Key('wallet_form_delete_button'),
                          style: TextButton.styleFrom(
                            backgroundColor: widget.canDelete
                                ? AppColors.dangerTint
                                : AppColors.soft,
                            foregroundColor: widget.canDelete
                                ? AppColors.danger
                                : AppColors.inkMuted,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                            ),
                          ),
                          onPressed: widget.canDelete ? _delete : null,
                          child: const Text('Hapus dompet'),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          key: const Key('wallet_form_save_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.charcoal,
                            foregroundColor: AppColors.paper,
                            disabledBackgroundColor: AppColors.line,
                            disabledForegroundColor: AppColors.inkMuted,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                            ),
                          ),
                          onPressed: _isValid ? _save : null,
                          child: const Text('Simpan dompet'),
                        ),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    key: const Key('wallet_form_save_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.charcoal,
                      foregroundColor: AppColors.paper,
                      disabledBackgroundColor: AppColors.line,
                      disabledForegroundColor: AppColors.inkMuted,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                    ),
                    onPressed: _isValid ? _save : null,
                    child: const Text('Simpan dompet'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
