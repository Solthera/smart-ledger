import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../providers.dart';
import '../../shared/sage_hero_scaffold.dart';
import 'category_form_sheet.dart';

class ManageCategoriesScreen extends ConsumerStatefulWidget {
  final String initialType;

  const ManageCategoriesScreen({super.key, this.initialType = 'out'});

  @override
  ConsumerState<ManageCategoriesScreen> createState() =>
      _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState
    extends ConsumerState<ManageCategoriesScreen> {
  late String _selectedType = widget.initialType;

  String get _typeLabel => switch (_selectedType) {
    'in' => 'pemasukan',
    'bill' => 'tagihan',
    _ => 'pengeluaran',
  };

  @override
  Widget build(BuildContext context) {
    final allCats = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final allRules = ref.watch(categoryRulesStreamProvider).valueOrNull ?? [];
    final filtered = allCats.where((c) => c.type == _selectedType).toList();

    final keywordsByCat = <int, List<String>>{};
    for (final rule in allRules) {
      keywordsByCat.putIfAbsent(rule.categoryId, () => []).add(rule.keyword);
    }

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
                    'Kelola kategori',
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
                  key: const Key('categories_add_top_button'),
                  onTap: () => showCategoryFormSheet(
                    context,
                    initialType: _selectedType,
                  ),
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
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.paper.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                children: [
                  _TabPill(
                    label: 'Pengeluaran',
                    selected: _selectedType == 'out',
                    onTap: () => setState(() => _selectedType = 'out'),
                  ),
                  _TabPill(
                    label: 'Pemasukan',
                    selected: _selectedType == 'in',
                    onTap: () => setState(() => _selectedType = 'in'),
                  ),
                  _TabPill(
                    label: 'Tagihan',
                    selected: _selectedType == 'bill',
                    onTap: () => setState(() => _selectedType = 'bill'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '${filtered.length} kategori $_typeLabel · Ketuk untuk ubah atau atur kata kunci',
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
                      for (var i = 0; i < filtered.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.line),
                        Builder(
                          builder: (_) {
                            final cat = filtered[i];
                            final kws = keywordsByCat[cat.id] ?? const [];
                            final subtitle = cat.isLocked
                                ? 'Kategori cadangan (tidak dapat dihapus)'
                                : kws.isNotEmpty
                                    ? 'Kata kunci: ${kws.take(4).join(', ')}'
                                    : 'Belum ada kata kunci otomatis';
                            return InkWell(
                              onTap: cat.isLocked
                                  ? null
                                  : () => showCategoryFormSheet(
                                        context,
                                        existing: cat,
                                        initialKeywords: kws,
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
                                        color: cat.isLocked
                                            ? AppColors.soft
                                            : AppColors.sageTint,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        AppIcons.fromName(cat.icon),
                                        size: 18,
                                        color: cat.isLocked
                                            ? AppColors.inkSecondary
                                            : AppColors.sageInk,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  cat.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTextStyles
                                                      .sectionTitle
                                                      .copyWith(fontSize: 14),
                                                ),
                                              ),
                                              if (!cat.isDefault) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.sageTint,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          AppRadius.pill,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'Custom',
                                                    style: AppTextStyles
                                                        .navLabel
                                                        .copyWith(
                                                          color:
                                                              AppColors.sageInk,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.caption,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!cat.isLocked) ...[
                                      const SizedBox(width: AppSpacing.sm),
                                      const Icon(
                                        AppIcons.pencil,
                                        size: 15,
                                        color: AppColors.inkMuted,
                                      ),
                                    ],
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
                  key: const Key('categories_add_bottom_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.charcoal,
                    foregroundColor: AppColors.paper,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                  ),
                  onPressed: () => showCategoryFormSheet(
                    context,
                    initialType: _selectedType,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(AppIcons.plus, size: 15),
                      const SizedBox(width: 8),
                      Text('Tambah kategori $_typeLabel'),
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

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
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
          height: 34,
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
