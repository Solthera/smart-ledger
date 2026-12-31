import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_tokens.dart';
import '../data/database/app_database.dart';
import '../providers.dart';
import 'app_bottom_sheet.dart';
import 'formatters.dart';

Future<int?> showWalletPickerSheet(
  BuildContext context, {
  int? initialWalletId,
}) {
  return showAppBottomSheet<int>(
    context,
    builder: (sheetContext) =>
        _WalletPickerBody(initialWalletId: initialWalletId),
  );
}

class _WalletPickerBody extends ConsumerStatefulWidget {
  final int? initialWalletId;

  const _WalletPickerBody({this.initialWalletId});

  @override
  ConsumerState<_WalletPickerBody> createState() => _WalletPickerBodyState();
}

class _WalletPickerBodyState extends ConsumerState<_WalletPickerBody> {
  Future<void> _addWallet() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah dompet baru'),
        content: TextField(
          key: const Key('new_wallet_name_input'),
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama dompet',
            hintText: 'Contoh: Bank Jago',
          ),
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
    if (name != null && name.isNotEmpty && mounted) {
      final id = await ref.read(walletRepositoryProvider).add(name);
      if (mounted) Navigator.of(context).pop(id);
    }
  }

  int _walletBalance(Wallet wallet, List<Transaction> allTx) {
    var bal = wallet.initialBalance;
    for (final tx in allTx) {
      if (tx.walletId == wallet.id) {
        bal += tx.direction == 'in' ? tx.amount : -tx.amount;
      }
    }
    return bal;
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletsStreamProvider).valueOrNull ?? [];
    final allTx = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final selectedId =
        widget.initialWalletId ??
        wallets.where((w) => w.isDefault).firstOrNull?.id ??
        wallets.firstOrNull?.id;

    return Padding(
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
                  child: Text('Pilih dompet', style: AppTextStyles.screenTitle),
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
            for (final wallet in wallets) ...[
              InkWell(
                onTap: () => Navigator.of(context).pop(wallet.id),
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: wallet.id == selectedId
                        ? AppColors.sageTint
                        : AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(
                      color: wallet.id == selectedId
                          ? AppColors.sage
                          : AppColors.line,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: wallet.id == selectedId
                              ? AppColors.paper
                              : AppColors.sageTint,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          AppIcons.wallet,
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
                              wallet.name,
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              formatRupiah(_walletBalance(wallet, allTx)),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      if (wallet.id == selectedId)
                        const Icon(
                          AppIcons.check,
                          size: 18,
                          color: AppColors.sageInk,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                key: const Key('wallet_add_new_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                ),
                onPressed: _addWallet,
                icon: const Icon(AppIcons.plus, size: 16),
                label: const Text('Tambah dompet baru'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
