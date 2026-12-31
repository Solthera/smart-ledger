import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_tokens.dart';
import '../data/database/app_database.dart';
import '../features/categories/category_form_sheet.dart';
import 'app_bottom_sheet.dart';

Future<int?> showCategoryPickerSheet(
  BuildContext context, {
  required List<Category> categories,
  int? initialCategoryId,
  String categoryType = 'out',
}) {
  return showAppBottomSheet<int>(
    context,
    builder: (sheetContext) => _CategoryPickerBody(
      categories: categories,
      initialCategoryId: initialCategoryId,
      categoryType: categoryType,
    ),
  );
}

class _CategoryPickerBody extends StatefulWidget {
  final List<Category> categories;
  final int? initialCategoryId;
  final String categoryType;

  const _CategoryPickerBody({
    required this.categories,
    this.initialCategoryId,
    required this.categoryType,
  });

  @override
  State<_CategoryPickerBody> createState() => _CategoryPickerBodyState();
}

class _CategoryPickerBodyState extends State<_CategoryPickerBody> {
  late int? _selectedId =
      widget.initialCategoryId ?? widget.categories.firstOrNull?.id;

  @override
  Widget build(BuildContext context) {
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
                  child: Text('Pilih kategori', style: AppTextStyles.screenTitle),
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
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: widget.categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (_, index) {
                  final cat = widget.categories[index];
                  final selected = _selectedId == cat.id;
                  return InkWell(
                    onTap: () => setState(() => _selectedId = cat.id),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.sageTint : AppColors.soft,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(
                          color: selected ? AppColors.sage : AppColors.line,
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
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 46,
              child: OutlinedButton(
                key: const Key('category_picker_add_new'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.soft,
                  foregroundColor: AppColors.sageInk,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                ),
                onPressed: () async {
                  final createdId = await showCategoryFormSheet(
                    context,
                    initialType: widget.categoryType,
                  );
                  if (createdId != null && context.mounted) {
                    Navigator.of(context).pop(createdId);
                  }
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(AppIcons.plus, size: 16),
                    SizedBox(width: 6),
                    Text('Tambah kategori baru'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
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
                onPressed: () => Navigator.of(context).pop(_selectedId),
                child: const Text('Terapkan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
