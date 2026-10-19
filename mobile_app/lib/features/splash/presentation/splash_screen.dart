import 'dart:math';

import 'package:flutter/material.dart';

import '../../../app_shell.dart';
import '../../../core/animation/app_animations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_mark.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.splashReveal);
    _scale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward().whenComplete(() {
      if (!mounted) return;
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          AppMotion.fadeThrough((_) => const AppShell()),
        );
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (_, child) => Transform.rotate(
                angle: sin(_controller.value * 2 * pi) * 0.06,
                child: child,
              ),
              child: const _HerbalLeaf(),
            ),
            const SizedBox(height: 20),
            AnimatedBuilder(
              animation: _controller,
              builder: (_, child) => Opacity(
                opacity: _fade.value,
                child: Transform.scale(scale: _scale.value, child: child),
              ),
              child: const BrandMark(iconSize: 56, textSize: 26),
            ),
          ],
        ),
      ),
    );
  }
}

/// Decorative herbal leaf flourish drawn behind the brand mark.
class _HerbalLeaf extends StatelessWidget {
  const _HerbalLeaf();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(96, 96),
      painter: _LeafPainter(),
    );
  }
}

class _LeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width;
    final leaf = Paint()
      ..color = AppTheme.accentWarmSoft
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(scale * 0.50, scale * 0.06)
      ..cubicTo(scale * 0.72, scale * 0.06, scale * 0.90, scale * 0.18, scale * 0.86, scale * 0.34)
      ..cubicTo(scale * 0.84, scale * 0.44, scale * 0.70, scale * 0.52, scale * 0.50, scale * 0.62)
      ..cubicTo(scale * 0.30, scale * 0.52, scale * 0.16, scale * 0.44, scale * 0.14, scale * 0.34)
      ..cubicTo(scale * 0.10, scale * 0.18, scale * 0.28, scale * 0.06, scale * 0.50, scale * 0.06)
      ..close();
    canvas.drawPath(path, leaf);

    final stem = Paint()..color = AppTheme.primaryDark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(scale * 0.50, scale * 0.02), width: scale * 0.06, height: scale * 0.14),
        Radius.circular(scale * 0.03),
      ),
      stem,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
