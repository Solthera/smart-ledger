import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/database/app_database.dart';
import '../../shared/formatters.dart';

const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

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

class SpendingTrendCard extends StatefulWidget {
  final DateTime month;
  final List<Transaction> monthTx;
  final bool showExpenseMode;
  final String? directionFilter;
  final int badgeAmount;
  final String? title;
  final String? badgeLabel;
  final double chartHeight;
  final VoidCallback? onTapCard;

  const SpendingTrendCard({
    super.key,
    required this.month,
    required this.monthTx,
    required this.showExpenseMode,
    this.directionFilter,
    required this.badgeAmount,
    this.title,
    this.badgeLabel,
    this.chartHeight = 96,
    this.onTapCard,
  });

  @override
  State<SpendingTrendCard> createState() => _SpendingTrendCardState();
}

class _SpendingTrendCardState extends State<SpendingTrendCard> {
  int? _selectedDayIndex;

  @override
  void didUpdateWidget(covariant SpendingTrendCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month ||
        oldWidget.directionFilter != widget.directionFilter ||
        oldWidget.showExpenseMode != widget.showExpenseMode) {
      _selectedDayIndex = null;
    }
  }

  int _defaultDayIndex(List<double> dailyTotals) {
    var bestIdx = 0;
    var bestVal = -1.0;
    for (var i = 0; i < dailyTotals.length; i++) {
      final v = dailyTotals[i].abs();
      if (v > bestVal) {
        bestVal = v;
        bestIdx = i;
      }
    }
    if (bestVal > 0) return bestIdx;
    final now = DateTime.now();
    if (now.year == widget.month.year && now.month == widget.month.month) {
      return (now.day - 1).clamp(0, dailyTotals.length - 1);
    }
    return (dailyTotals.length ~/ 2).clamp(0, dailyTotals.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(widget.month.year, widget.month.month + 1, 0).day;
    final dailyTotals = List<double>.filled(daysInMonth, 0);
    for (final tx in widget.monthTx) {
      final dayIdx = (tx.occurredAt.day - 1).clamp(0, daysInMonth - 1);
      if (widget.directionFilter != null) {
        if (tx.direction == widget.directionFilter) {
          dailyTotals[dayIdx] += tx.amount;
        }
      } else if (widget.showExpenseMode) {
        if (tx.direction == 'out') dailyTotals[dayIdx] += tx.amount;
      } else {
        dailyTotals[dayIdx] += tx.direction == 'in' ? tx.amount : -tx.amount;
      }
    }

    final cumulative = <double>[];
    var running = 0.0;
    for (final v in dailyTotals) {
      running += v;
      cumulative.add(running);
    }

    final activeIdx = (_selectedDayIndex ?? _defaultDayIndex(dailyTotals))
        .clamp(0, daysInMonth - 1);
    final activeDay = activeIdx + 1;
    final activeValue = dailyTotals[activeIdx].round().abs();
    final displayValue = activeValue > 0
        ? activeValue
        : cumulative[activeIdx].round().abs();

    final monthName = _monthNames[widget.month.month - 1];
    final shortMon = _shortMonths[widget.month.month - 1];
    final cardTitle = widget.title ?? 'Tren $monthName';
    final cardBadge = widget.badgeLabel ?? formatRupiah(widget.badgeAmount);

    final content = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.heroCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  cardTitle,
                  style: AppTextStyles.sectionTitle,
                ),
              ),
              if (cardBadge.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.charcoal,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    cardBadge,
                    style: AppTextStyles.navLabel.copyWith(
                      color: AppColors.paper,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final fraction = daysInMonth <= 1
                  ? 0.5
                  : activeIdx / (daysInMonth - 1);
              final pointerX = fraction * width;
              const pillApproxWidth = 132.0;
              final pillLeft = (pointerX - pillApproxWidth / 2)
                  .clamp(0.0, math.max(0.0, width - pillApproxWidth))
                  .toDouble();

              void updateScrub(Offset localPos) {
                if (width <= 0) return;
                final ratio = (localPos.dx / width).clamp(0.0, 1.0);
                final idx = (ratio * (daysInMonth - 1)).round();
                if (idx != _selectedDayIndex) {
                  setState(() => _selectedDayIndex = idx);
                }
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) => updateScrub(d.localPosition),
                onTapDown: (d) => updateScrub(d.localPosition),
                child: SizedBox(
                  height: widget.chartHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 28,
                        bottom: 0,
                        child: CustomPaint(
                          painter: _TrendCurvePainter(
                            values: cumulative,
                            activeIndex: activeIdx,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                      Positioned(
                        left: pillLeft,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.charcoal,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.sageLight,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$activeDay $shortMon · ${formatRupiah(displayValue)}',
                                style: AppTextStyles.navLabel.copyWith(
                                  color: AppColors.paper,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1 $shortMon', style: AppTextStyles.navLabel),
              Text('10 $shortMon', style: AppTextStyles.navLabel),
              Text('20 $shortMon', style: AppTextStyles.navLabel),
              Text('$daysInMonth $shortMon', style: AppTextStyles.navLabel),
            ],
          ),
        ],
      ),
    );

    if (widget.onTapCard == null) return content;
    return InkWell(
      key: const Key('home_trend_card'),
      onTap: widget.onTapCard,
      borderRadius: BorderRadius.circular(AppRadius.heroCard),
      child: content,
    );
  }
}

class _TrendCurvePainter extends CustomPainter {
  final List<double> values;
  final int activeIndex;

  _TrendCurvePainter({required this.values, required this.activeIndex});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) return;

    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final range = (maxVal - minVal).abs();

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : (i / (values.length - 1)) * size.width;
      final normalized = range == 0 ? 0.5 : (values[i] - minVal) / range;
      final y = size.height - 8 - normalized * (size.height - 16);
      points.add(Offset(x, y));
    }

    // Vertical dashed crosshair at activeIndex.
    final activePoint = points[activeIndex.clamp(0, points.length - 1)];
    final dashPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1.2;
    const dashLen = 4.0;
    const dashGap = 4.0;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(activePoint.dx, y),
        Offset(activePoint.dx, math.min(y + dashLen, size.height)),
        dashPaint,
      );
      y += dashLen + dashGap;
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final areaPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.sage.withValues(alpha: 0.18),
            AppColors.sage.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = AppColors.sage
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // Halo ring + active dot centered directly on the curve.
    canvas.drawCircle(
      activePoint,
      8,
      Paint()..color = AppColors.sage.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      activePoint,
      4.5,
      Paint()..color = AppColors.sage,
    );
    canvas.drawCircle(
      activePoint,
      4.5,
      Paint()
        ..color = AppColors.paper
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _TrendCurvePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.activeIndex != activeIndex;
}
