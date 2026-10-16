import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.iconSize = 40, this.textSize = 20});

  final double iconSize;
  final double textSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: iconSize,
          height: iconSize,
          child: CustomPaint(painter: _MedishopSymbolPainter()),
        ),
        const SizedBox(width: 10),
        Text(
          'MEDISHOP',
          style: TextStyle(
            color: AppTheme.secondaryColor,
            fontWeight: FontWeight.w700,
            fontSize: textSize,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class _MedishopSymbolPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width;
    final background = Paint()..color = AppTheme.primaryColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(scale * 0.25)),
      background,
    );

    final white = Paint()..color = Colors.white;
    final plus = Path()
      ..moveTo(scale * 0.44, scale * 0.30)
      ..lineTo(scale * 0.56, scale * 0.30)
      ..quadraticBezierTo(scale * 0.61, scale * 0.30, scale * 0.61, scale * 0.35)
      ..lineTo(scale * 0.61, scale * 0.44)
      ..lineTo(scale * 0.70, scale * 0.44)
      ..quadraticBezierTo(scale * 0.75, scale * 0.44, scale * 0.75, scale * 0.49)
      ..lineTo(scale * 0.75, scale * 0.56)
      ..quadraticBezierTo(scale * 0.75, scale * 0.61, scale * 0.70, scale * 0.61)
      ..lineTo(scale * 0.61, scale * 0.61)
      ..lineTo(scale * 0.61, scale * 0.70)
      ..quadraticBezierTo(scale * 0.61, scale * 0.75, scale * 0.56, scale * 0.75)
      ..lineTo(scale * 0.44, scale * 0.75)
      ..quadraticBezierTo(scale * 0.39, scale * 0.75, scale * 0.39, scale * 0.70)
      ..lineTo(scale * 0.39, scale * 0.61)
      ..lineTo(scale * 0.30, scale * 0.61)
      ..quadraticBezierTo(scale * 0.25, scale * 0.61, scale * 0.25, scale * 0.56)
      ..lineTo(scale * 0.25, scale * 0.49)
      ..quadraticBezierTo(scale * 0.25, scale * 0.44, scale * 0.30, scale * 0.44)
      ..lineTo(scale * 0.39, scale * 0.44)
      ..lineTo(scale * 0.39, scale * 0.35)
      ..quadraticBezierTo(scale * 0.39, scale * 0.30, scale * 0.44, scale * 0.30)
      ..close();
    canvas.drawPath(plus, white);

    final leaf = Path()
      ..moveTo(scale * 0.66, scale * 0.12)
      ..cubicTo(scale * 0.80, scale * 0.04, scale * 0.97, scale * 0.10, scale * 0.90, scale * 0.29)
      ..cubicTo(scale * 0.87, scale * 0.40, scale * 0.74, scale * 0.42, scale * 0.65, scale * 0.34)
      ..cubicTo(scale * 0.61, scale * 0.27, scale * 0.62, scale * 0.18, scale * 0.66, scale * 0.12)
      ..close();
    canvas.drawPath(leaf, Paint()..color = const Color(0xFF92C96E));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}