import 'dart:async';

import 'package:flutter/material.dart';

import '../animation/app_animations.dart';
import '../theme/app_theme.dart';

/// Auto-playing carousel used for the home hero banners and product strips.
///
/// [items] are the page widgets; [onPageTap] fires when a page is tapped.
/// Pages advance automatically every [autoPlayInterval] unless the user is
/// actively dragging.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({
    super.key,
    required this.items,
    this.height = 200,
    this.autoPlayInterval = const Duration(seconds: 5),
    this.onPageTap,
    this.dotColor,
    this.activeDotColor,
  });

  final List<Widget> items;
  final double height;
  final Duration autoPlayInterval;
  final ValueChanged<int>? onPageTap;
  final Color? dotColor;
  final Color? activeDotColor;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController(initialPage: 0);
  int _current = 0;
  Timer? _autoPlayTimer;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      if (_pageController.hasClients && _pageController.page != null) {
        final newPage = _pageController.page!.round();
        if (_current != newPage && mounted) {
          setState(() => _current = newPage);
        }
      }
    });
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    if (widget.items.length <= 1) return;
    _autoPlayTimer = Timer.periodic(widget.autoPlayInterval, (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_current + 1) % widget.items.length;
      _pageController.animateToPage(
        next,
        duration: AppMotion.normal,
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = widget.dotColor ?? AppTheme.mutedText;
    final active = widget.activeDotColor ?? AppTheme.primaryColor;

    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.items.length,
            onPageChanged: (index) {
              setState(() => _current = index);
              _startAutoPlay();
            },
            itemBuilder: (_, index) => GestureDetector(
              onTap: widget.onPageTap == null ? null : () => widget.onPageTap!(index),
              child: widget.items[index],
            ),
          ),
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.items.length, (index) {
                final activeIndex = index == _current;
                return AnimatedContainer(
                  duration: AppMotion.fast,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: activeIndex ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: activeIndex ? active : dot.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// A single hero banner card with image, headline and call-to-action.
class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.image,
    required this.headline,
    this.subhead,
    this.buttonLabel,
    this.onButtonTap,
    this.imageFit = BoxFit.cover,
  });

  final String image;
  final String headline;
  final String? subhead;
  final String? buttonLabel;
  final VoidCallback? onButtonTap;
  final BoxFit imageFit;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        fit: StackFit.expand,
          children: [
            Image.network(image, fit: imageFit,
                errorBuilder: (_, _, _) => ColoredBox(
                      color: AppTheme.primaryDark,
                      child: const Center(
                          child: Icon(Icons.local_florist_rounded,
                              color: Colors.white70, size: 64)),
                    )),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
              ),
            ),
          ),
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(headline,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22, height: 1.2)),
                if (subhead != null && subhead!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(subhead!,
                      style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4)),
                ],
                if (buttonLabel != null && onButtonTap != null) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: onButtonTap,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(buttonLabel!,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
