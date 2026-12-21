import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Sterling's single replaceable in-app mark. Two currents meet inside a drop.
class SterlingMark extends StatelessWidget {
  const SterlingMark({super.key, this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: _Drop()),
  );
}

class _Drop extends CustomPainter {
  const _Drop();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final drop = Path()
      ..moveTo(32, 1)
      ..cubicTo(22, 14, 8, 26, 8, 39)
      ..cubicTo(8, 53, 19, 63, 32, 63)
      ..cubicTo(45, 63, 56, 53, 56, 39)
      ..cubicTo(56, 26, 42, 14, 32, 1)
      ..close();
    canvas.clipPath(drop, doAntiAlias: true);
    canvas.drawColor(AppColors.info, BlendMode.srcOver);
    final wave = Path()
      ..moveTo(0, 34)
      ..cubicTo(19, 52, 38, 13, 64, 35)
      ..lineTo(64, 64)
      ..lineTo(0, 64)
      ..close();
    canvas.drawPath(wave, Paint()..color = AppColors.aqua);
    canvas.drawPath(
      Path()
        ..moveTo(2, 41)
        ..cubicTo(25, 57, 41, 24, 64, 41)
        ..lineTo(64, 64)
        ..lineTo(0, 64)
        ..close(),
      Paint()..color = AppColors.ocean,
    );
    canvas.drawPath(
      Path()
        ..moveTo(17, 32)
        ..quadraticBezierTo(21, 24, 30, 16),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_Drop oldDelegate) => false;
}
