import 'package:flutter/material.dart';

/// Centralized animation timing/curves so the app feels consistent.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 220);
  static const Duration normal = Duration(milliseconds: 350);
  static const Duration slow = Duration(milliseconds: 550);

  static const Curve ease = Curves.easeInOutCubic;
  static const Curve spring = Curves.elasticOut;
  static const Curve bounce = Curves.bounceOut;

  static const Duration splashReveal = Duration(milliseconds: 900);
  static const Duration pageTransition = Duration(milliseconds: 300);
  static const Duration carouselAutoPlay = Duration(seconds: 4);
  static const Duration cardHover = Duration(milliseconds: 150);

  /// Shared page route transition builder (fade-through).
  static Route<T> fadeThrough<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
        pageBuilder: (context, animation, secondaryAnimation) => builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
        transitionDuration: pageTransition,
      );
}
