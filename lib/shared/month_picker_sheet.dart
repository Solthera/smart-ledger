import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_tokens.dart';
import 'app_bottom_sheet.dart';

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

Future<DateTime?> showMonthPickerSheet(
  BuildContext context, {
  required DateTime initialMonth,
}) {
  return showAppBottomSheet<DateTime>(
    context,
    builder: (sheetContext) => _MonthPickerBody(initialMonth: initialMonth),
  );
}

class _MonthPickerBody extends StatefulWidget {
  final DateTime initialMonth;

  const _MonthPickerBody({required this.initialMonth});

  @override
  State<_MonthPickerBody> createState() => _MonthPickerBodyState();
}

class _MonthPickerBodyState extends State<_MonthPickerBody> {
  late int _year = widget.initialMonth.year;
  late int _month = widget.initialMonth.month;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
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
                  child: Text('Pilih periode', style: AppTextStyles.screenTitle),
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
            Container(
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => _year--),
                    icon: const Icon(
                      AppIcons.chevronLeft,
                      size: 18,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '$_year',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.sectionTitle,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _year++),
                    icon: const Icon(
                      AppIcons.chevronRight,
                      size: 18,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                childAspectRatio: 1.9,
              ),
              itemBuilder: (_, index) {
                final m = index + 1;
                final selected = _month == m;
                final isCurrent = _year == now.year && m == now.month;
                return InkWell(
                  onTap: () => setState(() => _month = m),
                  borderRadius: BorderRadius.circular(AppRadius.input),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.charcoal
                          : isCurrent
                              ? AppColors.sageTint
                              : AppColors.soft,
                      borderRadius: BorderRadius.circular(AppRadius.input),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _shortMonths[index],
                      style: AppTextStyles.caption.copyWith(
                        color: selected
                            ? AppColors.paper
                            : isCurrent
                                ? AppColors.sageInk
                                : AppColors.inkSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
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
                onPressed: () =>
                    Navigator.of(context).pop(DateTime(_year, _month)),
                child: const Text('Terapkan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
