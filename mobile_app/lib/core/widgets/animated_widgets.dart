import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shimmer skeleton shown while product/card content loads.
class ShimmerLoader extends StatefulWidget {
  const ShimmerLoader({super.key, this.width = double.infinity, this.height = 14, this.radius = 8});

  final double width;
  final double height;
  final double radius;

  @override
  State<ShimmerLoader> createState() => _ShimmerLoaderState();
}

class _ShimmerLoaderState extends State<ShimmerLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _offset = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Colors.grey[200]!;
    final highlight = Colors.grey[300]!;
    return AnimatedBuilder(
      animation: _offset,
      builder: (_, child) => ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [base, highlight, base],
            stops: const [0.0, 0.5, 1.0],
            transform: GradientRotation(_offset.value),
          ).createShader(bounds),
          child: Container(color: base, width: widget.width, height: widget.height),
        ),
      ),
    );
  }
}

/// A product-height shimmer block (image + title + price lines).
class ProductShimmer extends StatelessWidget {
  const ProductShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: const ShimmerLoader(height: 120, radius: 14)),
          const SizedBox(height: 10),
          const ShimmerLoader(width: 150, height: 16, radius: 8),
          const SizedBox(height: 6),
          const ShimmerLoader(width: 90, height: 14, radius: 7),
          const SizedBox(height: 5),
          const ShimmerLoader(width: double.infinity, height: 36, radius: 18),
        ],
      ),
    );
  }
}

/// Section title + optional action with an animated entrance.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action, this.onAction, this.subtitle});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 0.2)),
            if (action != null)
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(action!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
          ],
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: TextStyle(color: AppTheme.mutedText, fontSize: 12, height: 1.4)),
        ],
      ],
    );
  }
}

/// Small themed chip used for category / offer labels.
class PillBadge extends StatelessWidget {
  const PillBadge({super.key, required this.label, this.color, this.textColor});

  final String label;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? AppTheme.accentWarmSoft;
    final fg = textColor ?? AppTheme.primaryDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 0.4)),
    );
  }
}
