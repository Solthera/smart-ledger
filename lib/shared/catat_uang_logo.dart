import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';

/// App logo Opsi A (Dompet huruf "C") inside a white squircle.
class CatatUangLogo extends StatelessWidget {
  final double size;

  const CatatUangLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final markSize = size * (64.0 / 96.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(
          size * (AppRadius.logoSquircle / 96.0),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size.square(markSize),
        painter: _CatatUangLogoPainter(),
      ),
    );
  }
}

class _CatatUangLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas.save();
    canvas.scale(s, s);

    final bodyPath = Path()
      ..moveTo(16, 2)
      ..lineTo(48, 2)
      ..cubicTo(55.7, 2, 62, 8.3, 62, 16)
      ..lineTo(62, 19)
      ..lineTo(36, 19)
      ..cubicTo(28.8, 19, 23, 24.8, 23, 32)
      ..cubicTo(23, 39.2, 28.8, 45, 36, 45)
      ..lineTo(62, 45)
      ..lineTo(62, 48)
      ..cubicTo(62, 55.7, 55.7, 62, 48, 62)
      ..lineTo(16, 62)
      ..cubicTo(8.3, 62, 2, 55.7, 2, 48)
      ..lineTo(2, 16)
      ..cubicTo(2, 8.3, 8.3, 2, 16, 2)
      ..close();

    final claspPath = Path()
      ..moveTo(36, 24)
      ..lineTo(62, 24)
      ..lineTo(62, 40)
      ..lineTo(36, 40)
      ..cubicTo(31.6, 40, 28, 36.4, 28, 32)
      ..cubicTo(28, 27.6, 31.6, 24, 36, 24)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = AppColors.sage);
    canvas.drawPath(claspPath, Paint()..color = AppColors.charcoal);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
