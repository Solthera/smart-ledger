import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../../shared/app_bottom_sheet.dart';
import '../../shared/app_routes.dart';

Future<int?> showCategoryFormSheet(
  BuildContext context, {
  String initialType = 'out',
  Category? existing,
  List<String> initialKeywords = const [],
}) {
  return showAppBottomSheet<int>(
    context,
    builder: (sheetCtx) => _CategoryFormBody(
      initialType: existing?.type ?? initialType,
      existing: existing,
      initialKeywords: initialKeywords,
    ),
  );
}

class _CategoryFormBody extends ConsumerStatefulWidget {
  final String initialType;
  final Category? existing;
  final List<String> initialKeywords;

  const _CategoryFormBody({
    required this.initialType,
    this.existing,
    required this.initialKeywords,
  });

  @override
  ConsumerState<_CategoryFormBody> createState() => _CategoryFormBodyState();
}

class _CategoryFormBodyState extends ConsumerState<_CategoryFormBody> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final TextEditingController _keywordsController = TextEditingController(
    text: widget.initialKeywords.join(', '),
  );
  late String _type = widget.initialType;
  late String _icon = widget.existing?.icon ?? 'coffee';
  bool _saving = false;

  bool get _isValid => _nameController.text.trim().isNotEmpty && !_saving;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _keywordsController.dispose();
    super.dispose();
  }

  List<String> _parseKeywords() {
    return _keywordsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _save() async {
    if (!_isValid) return;
    setState(() => _saving = true);
    final repo = ref.read(categoryRepositoryProvider);
    final keywords = _parseKeywords();
    int resultId;
    if (widget.existing != null) {
      await repo.update(
        widget.existing!.id,
        name: _nameController.text.trim(),
        icon: _icon,
        keywords: keywords,
      );
      resultId = widget.existing!.id;
    } else {
      resultId = await repo.add(
        name: _nameController.text.trim(),
        type: _type,
        icon: _icon,
        keywords: keywords,
      );
    }
    if (mounted) Navigator.of(context).pop(resultId);
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null || existing.isLocked) return;
    final repo = ref.read(categoryRepositoryProvider);
    final txCount = await repo.countTransactions(existing.id);
    if (!mounted) return;

    final confirmed = await showAppCenterDialog<bool>(
      context,
      builder: (dialogCtx) => Padding(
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
            Text(
              'Hapus kategori "${existing.name}"?',
              textAlign: TextAlign.center,
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              txCount > 0
                  ? '$txCount transaksi akan otomatis dipindahkan ke kategori Lainnya.'
                  : 'Kategori ini akan dihapus dari daftar.',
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
                      onPressed: () => Navigator.of(dialogCtx).pop(false),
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

    if (confirmed == true && mounted) {
      await repo.deleteSafe(existing.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final canDelete = isEdit && !widget.existing!.isLocked;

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
                      isEdit ? 'Ubah kategori' : 'Tambah kategori',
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
              const SizedBox(height: AppSpacing.md),
              if (!isEdit) ...[
                const Text('Tipe kategori', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    _TypeChip(
                      label: 'Pengeluaran',
                      selected: _type == 'out',
                      onTap: () => setState(() => _type = 'out'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _TypeChip(
                      label: 'Pemasukan',
                      selected: _type == 'in',
                      onTap: () => setState(() => _type = 'in'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _TypeChip(
                      label: 'Tagihan',
                      selected: _type == 'bill',
                      onTap: () => setState(() => _type = 'bill'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              TextField(
                key: const Key('category_name_input'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama kategori',
                  hintText: 'Contoh: Kopi & Nongkrong',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Pilih ikon', style: AppTextStyles.caption),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final slug in AppIcons.selectableCategoryIcons)
                    InkWell(
                      onTap: () => setState(() => _icon = slug),
                      borderRadius: BorderRadius.circular(AppRadius.input),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _icon == slug
                              ? AppColors.sageTint
                              : AppColors.soft,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          border: Border.all(
                            color: _icon == slug
                                ? AppColors.sage
                                : AppColors.line,
                            width: _icon == slug ? 1.5 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          AppIcons.fromName(slug),
                          size: 18,
                          color: _icon == slug
                              ? AppColors.sageInk
                              : AppColors.inkSecondary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('category_keywords_input'),
                controller: _keywordsController,
                decoration: const InputDecoration(
                  labelText: 'Kata kunci auto-catat (opsional)',
                  hintText: 'Pisahkan koma, mis. fore, kenangan, starbucks',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: FilledButton(
                        key: const Key('category_save_button'),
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
                        child: const Text('Simpan kategori'),
                      ),
                    ),
                  ),
                  if (canDelete) ...[
                    const SizedBox(width: AppSpacing.md),
                    SizedBox(
                      height: 50,
                      child: TextButton(
                        key: const Key('category_delete_button'),
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.dangerTint,
                          foregroundColor: AppColors.danger,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                        ),
                        onPressed: _confirmDelete,
                        child: const Text('Hapus'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
