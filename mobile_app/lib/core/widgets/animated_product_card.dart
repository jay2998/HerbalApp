import 'package:flutter/material.dart';

import '../../../core/animation/app_animations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/animated_widgets.dart';
import '../../../core/widgets/product_display.dart';
import '../../../core/api/storefront_api.dart';

/// Reusable animated product card used on Home and Shop.
///
/// [shimmer] renders a skeleton instead of real content while data loads.
/// [heroTag] enables a shared-element transition to a product detail page.
class AnimatedProductCard extends StatefulWidget {
  const AnimatedProductCard({
    super.key,
    required this.api,
    required this.product,
    this.onSignInTap,
    this.shimmer = false,
    this.heroTag,
    this.width = 170,
    this.onTap,
    this.onWishlistTap,
  });

  final StorefrontApi api;
  final Map<String, dynamic> product;
  final VoidCallback? onSignInTap;
  final bool shimmer;
  final String? heroTag;
  final double width;
  final VoidCallback? onTap;
  final VoidCallback? onWishlistTap;

  @override
  State<AnimatedProductCard> createState() => _AnimatedProductCardState();
}

class _AnimatedProductCardState extends State<AnimatedProductCard> {
  bool _pressed = false;
  bool _busy = false;

  void _onTapDown(_) => setState(() => _pressed = true);
  void _onTapUp(_) => setState(() => _pressed = false);
  void _onTapCancel() => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    if (widget.shimmer) {
      return const ProductShimmer();
    }

    final display = ProductDisplay.of(widget.product, widget.api.imageUrl(widget.product) ?? '');
    final productId = int.tryParse('${widget.product['id']}');
    final inStock = display.inStock;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: AppMotion.cardHover,
        curve: Curves.easeOut,
        child: Container(
          width: widget.width,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderLight),
            boxShadow: [
              BoxShadow(
                color: AppTheme.cardShadow,
                blurRadius: _pressed ? 4 : 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: widget.heroTag ?? 'product-${widget.product['id']}',
                          child: ProductImage(url: display.imageUrl, fit: BoxFit.cover),
                        ),
                        if (!inStock)
                          const Positioned(left: 8, top: 8, child: _SoldOutBadge()),
                        if (display.hasDiscount)
                          Positioned(
                            left: 8,
                            top: 8,
                            child: _DiscountBadge(percent: display.discountPercent),
                          ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton.filledTonal(
                            tooltip: 'Save to wishlist',
                            icon: const Icon(Icons.favorite_border_rounded, size: 17),
                            constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                            padding: EdgeInsets.zero,
                            onPressed: productId == null ? null : () async {
                              if (widget.onWishlistTap != null) {
                                widget.onWishlistTap!();
                                return;
                              }
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                await widget.api.addWishlistItem(productId);
                                if (mounted) {
                                  messenger.showSnackBar(const SnackBar(content: Text('Added to wishlist')));
                                }
                              } catch (_) {
                                if (mounted) {
                                  messenger.showSnackBar(const SnackBar(content: Text('Could not add to wishlist')));
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${widget.product['name'] ?? 'Product'}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.25),
              ),
              const SizedBox(height: 6),
              ProductPriceText(display: display, size: 13),
              const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: productId == null || !inStock || _busy ? null : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      setState(() => _busy = true);
                      try {
                        await widget.api.addCartItem(productId);
                        if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Added to cart')));
                      } catch (_) {
                        if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Could not add to cart')));
                      } finally {
                        if (mounted) setState(() => _busy = false);
                      }
                    },
                  style: FilledButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(inStock ? Icons.add_shopping_cart_rounded : Icons.remove_shopping_cart_outlined,
                          size: 16),
                      const SizedBox(width: 6),
                      Text(inStock ? 'Add' : 'Out', style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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

class _SoldOutBadge extends StatelessWidget {
  const _SoldOutBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)]),
      child: const Text('SOLD OUT', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
    );
  }
}

class _DiscountBadge extends StatelessWidget {
  const _DiscountBadge({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: const Color(0xFFB42318), borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)]),
      child: Text('−$percent%', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}
