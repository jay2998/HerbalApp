import 'package:flutter/material.dart';

import '../../../core/api/storefront_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/product_display.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product});

  final Map<String, dynamic> product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final StorefrontApi _api = StorefrontApi();
  int _quantity = 1;
  bool _busy = false;
  Future<List<Map<String, dynamic>>>? _relatedFuture;

  ProductDisplay get _display => ProductDisplay.of(widget.product, _api.imageUrl(widget.product) ?? '');

  int get _maxQty => int.tryParse('${widget.product['stock_quantity'] ?? 0}') ?? 0;
  bool get _inStock => _maxQty > 0;

  String get _category => '${widget.product['category_name'] ?? widget.product['category'] ?? ''}';

  @override
  void initState() {
    super.initState();
    if (_category.isNotEmpty) {
      _relatedFuture = _api.getProducts(limit: 20).then((all) => all
          .where((p) => '${p['category_name'] ?? p['category'] ?? ''}' == _category && int.tryParse('${p['id']}') != int.tryParse('${widget.product['id']}'))
          .take(4)
          .toList());
    }
  }

  Future<void> _addToCart() async {
    if (!_inStock || _busy) return;
    setState(() => _busy = true);
    try {
      final id = int.tryParse('${widget.product['id']}');
      if (id == null) throw const FormatException('Invalid product id');
      await _api.addCartItem(id, quantity: _quantity);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added $_quantity to cart')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not add to cart')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final images = (product['images'] as List?)?.whereType<String>().toList() ??
        (product['image_url'] != null ? [product['image_url'] as String] : <String>[]);
    final cover = _display.imageUrl ?? images.firstOrNull ?? '';
    final id = int.tryParse('${product['id']}');

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text('${product['name'] ?? 'Product'}', maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Save to wishlist',
            icon: const Icon(Icons.favorite_border_rounded),
            onPressed: id == null
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await _api.addWishlistItem(id);
                      if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Added to wishlist')));
                    } catch (_) {
                      if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Could not add to wishlist')));
                    }
                  },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (cover.isNotEmpty) ...[
            Container(
              height: 320,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F8F5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Hero(
                  tag: 'product-${product['id']}',
                  child: Image.network(
                    cover,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Center(child: Icon(Icons.spa_outlined, color: AppTheme.primaryColor, size: 52)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (product['category_name'] != null)
            Text(
              '${product['category_name']}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.18, color: AppTheme.primaryColor),
            ),
          const SizedBox(height: 8),
          Text(
            '${product['name'] ?? 'Product'}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, height: 1.15),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 16),
              const SizedBox(width: 6),
              Text(
                'No reviews yet — be the first',
                style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'PKR ${_trim(_display.price)}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
              if (_display.hasDiscount) ...[
                const SizedBox(width: 8),
                Text(
                  'PKR ${_trim(_display.originalPrice)}',
                  style: TextStyle(fontSize: 14, color: AppTheme.mutedText, decoration: TextDecoration.lineThrough),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Color(0xFFB42318), borderRadius: BorderRadius.circular(8)),
                  child: Text('-${_display.discountPercent}%', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _inStock ? const Color(0xFF16A34A) : const Color(0xFFB42318),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _inStock ? 'In stock' : 'Sold out',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: _inStock ? const Color(0xFF16A34A) : const Color(0xFFB42318),
                ),
              ),
              if (_inStock && _maxQty <= 5) ...[
                const SizedBox(width: 8),
                Text('Only $_maxQty left', style: const TextStyle(fontSize: 12, color: Color(0xFFB45309))),
              ],
            ],
          ),
          const SizedBox(height: 20),
          const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _inStock && !_busy && _quantity > 1 ? () => setState(() => _quantity--) : null,
                ),
                Text('$_quantity', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _inStock && !_busy && _quantity < _maxQty ? () => setState(() => _quantity++) : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _inStock && !_busy ? _addToCart : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppTheme.primaryColor.withValues(alpha: 0.4),
              ),
              child: _busy
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_inStock ? 'Add to cart' : 'Sold out', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
          if (product['description'] != null && '${product['description']}'.isNotEmpty) ...[
            const SizedBox(height: 26),
            const Text('Description', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 8),
            Text(
              '${product['description']}',
              style: TextStyle(color: AppTheme.secondaryColor, height: 1.55, fontSize: 14),
            ),
          ],
          if (product['specifications'] != null && '${product['specifications']}'.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text('Specifications', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 8),
            Text(
              '${product['specifications']}',
              style: TextStyle(color: AppTheme.secondaryColor, height: 1.55, fontSize: 14),
            ),
          ],
          if (_category.isNotEmpty && _relatedFuture != null) ...[
            const SizedBox(height: 26),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _relatedFuture,
              builder: (context, snapshot) {
                final related = snapshot.data ?? const [];
                if (related.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('More from this category', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 230,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: related.length,
                        itemBuilder: (context, index) => SizedBox(
                          width: 150,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                  width: 150,
                                  height: 150,
                                  child: Hero(
                                    tag: 'product-${related[index]['id']}',
                                    child: Image.network(
                                      _api.imageUrl(related[index]) ?? '',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFF0F8F5), child: Icon(Icons.spa_outlined, color: AppTheme.primaryColor, size: 32)),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${related[index]['name'] ?? 'Product'}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              Text(
                                'PKR ${_trim(ProductDisplay.of(related[index], _api.imageUrl(related[index]) ?? '').price)}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(product: related[index]),
                                )),
                                style: FilledButton.styleFrom(
                                  minimumSize: Size.zero,
                                  padding: EdgeInsets.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  backgroundColor: AppTheme.primaryColor,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('View', style: TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  String _trim(double value) {
    return value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
