import 'package:flutter/material.dart';

/// Mirrors the storefront's product card rules: cover image (with the pharmacy
/// themed fallback the site uses when a product has no photo), stock state and
/// the price the backend already computed (final_price / discount fields).
class ProductDisplay {
  const ProductDisplay({
    required this.imageUrl,
    required this.originalPrice,
    required this.price,
    required this.hasDiscount,
    required this.discountPercent,
    required this.inStock,
  });

  final String? imageUrl;
  final double originalPrice;
  final double price;
  final bool hasDiscount;
  final int discountPercent;
  final bool inStock;

  static const fallbackImage =
      'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=800&q=85';

  factory ProductDisplay.of(Map<String, dynamic> product, String baseUrl) {
    final coverImage = _resolveImage(product, baseUrl);
    final original = _toNumber(product['original_price'] ?? product['price']);
    var price = product['final_price'] != null ? _toNumber(product['final_price']) : original;

    if (product['final_price'] == null) {
      final discountValue = _toNumber(product['discount_value']);
      final discountType = '${product['discount_type'] ?? ''}'.toLowerCase();
      if (discountType.isNotEmpty && discountValue > 0) {
        price = discountType == 'percentage' ? original - (original * discountValue) / 100 : original - discountValue;
      }
    }
    if (price < 0) price = 0;
    if (price > original) price = original;

    final hasDiscount = product['has_discount'] == true || price < original;
    final percent = product['discount_percent'] != null
        ? _toNumber(product['discount_percent']).round()
        : (hasDiscount && original > 0 ? (((original - price) / original) * 100).round() : 0);

    return ProductDisplay(
      imageUrl: coverImage ?? fallbackImage,
      originalPrice: original,
      price: price,
      hasDiscount: hasDiscount,
      discountPercent: percent,
      inStock: _toNumber(product['stock_quantity']) > 0,
    );
  }

  /// Product cards use `images[0]` (cover) exactly like the storefront, then
  /// fall back to `image_url`.
  static String? _resolveImage(Map<String, dynamic> product, String baseUrl) {
    final images = product['images'];
    if (images is List && images.isNotEmpty) {
      final cover = '${images.first ?? ''}'.trim();
      if (cover.isNotEmpty) return _resolvePath(cover, baseUrl);
    }
    final single = '${product['image_url'] ?? ''}'.trim();
    if (single.isNotEmpty) return _resolvePath(single, baseUrl);
    return null;
  }

  static String _resolvePath(String raw, String baseUrl) {
    final uri = Uri.tryParse(raw);
    if (uri != null && uri.hasScheme) return raw;
    return Uri.parse(baseUrl).resolve(raw).toString();
  }

  static double _toNumber(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}'.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0;
  }
}

/// Product photo with the app's mint placeholder while it loads and a themed
/// fallback if the upload is gone, so a heavy upload never leaves a blank box.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, this.url, this.width, this.fit = BoxFit.cover});

  final String? url;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return ColoredBox(
        color: const Color(0xFFF0F8F5),
        child: Center(
          child: Image.network(ProductDisplay.fallbackImage, fit: fit, cacheWidth: _cacheWidth),
        ),
      );
    }
    return Image.network(
      url!,
      fit: fit,
      cacheWidth: _cacheWidth,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const ColoredBox(color: Color(0xFFF0F8F5), child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
      errorBuilder: (_, _, _) => ColoredBox(
        color: const Color(0xFFF0F8F5),
        child: Center(child: Image.network(ProductDisplay.fallbackImage, fit: fit, cacheWidth: _cacheWidth)),
      ),
    );
  }

  int? get _cacheWidth => width == null ? 600 : (width! * 2).round();
}

class ProductPriceText extends StatelessWidget {
  const ProductPriceText({super.key, required this.display, this.size = 15});

  final ProductDisplay display;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 2,
      children: [
        Text(
          'PKR ${_trim(display.price)}',
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w700),
        ),
        if (display.hasDiscount)
          Text(
            'PKR ${_trim(display.originalPrice)}',
            style: TextStyle(
              fontSize: size - 3,
              color: const Color(0xFF7B948B),
              decoration: TextDecoration.lineThrough,
              decorationColor: const Color(0xFF7B948B),
            ),
          ),
      ],
    );
  }

  static String _trim(double value) {
    return value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }
}