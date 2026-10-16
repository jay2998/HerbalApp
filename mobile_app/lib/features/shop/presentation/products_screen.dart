import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/api/storefront_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/product_display.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, this.onMenuTap, this.onSignInTap, this.tabRefresh});

  final VoidCallback? onMenuTap;
  final VoidCallback? onSignInTap;
  final ValueListenable<int>? tabRefresh;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final StorefrontApi _api = StorefrontApi();
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Map<String, dynamic>>> _productsFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadContent();
    widget.tabRefresh?.addListener(_loadContent);
  }

  @override
  void dispose() {
    widget.tabRefresh?.removeListener(_loadContent);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadContent() async {
    _productsFuture = _api.getProducts(limit: 100);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Open menu', onPressed: widget.onMenuTap, icon: const Icon(Icons.menu_rounded)),
        title: const Text('Shop'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search products',
                prefixIcon: Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _ShopMessage(
                    icon: Icons.cloud_off_outlined,
                    title: 'Shop is unavailable right now',
                    message: 'Check your connection and try again.',
                    action: 'Try again',
                    onAction: _loadContent,
                  );
                }

                final allProducts = snapshot.data ?? const [];
                if (allProducts.isEmpty) {
                  return const _ShopMessage(
                    icon: Icons.inventory_2_outlined,
                    title: 'No products available yet',
                    message: 'New essentials will appear here as they are added to the shop.',
                  );
                }

                final products = allProducts.where((item) {
                  return '${item['name'] ?? ''}'.toLowerCase().contains(_query);
                }).toList();
                if (products.isEmpty) {
                  return const _ShopMessage(
                    icon: Icons.search_off_rounded,
                    title: 'No matching products',
                    message: 'Try a different search.',
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: () async {
                    setState(() => _loadContent());
                    await _productsFuture;
                  },
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.68,
                    ),
                    itemCount: products.length,
                    itemBuilder: (context, index) => _ShopProductCard(api: _api, product: products[index], onSignInTap: widget.onSignInTap),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopProductCard extends StatelessWidget {
  const _ShopProductCard({required this.api, required this.product, this.onSignInTap});

  final StorefrontApi api;
  final Map<String, dynamic> product;
  final VoidCallback? onSignInTap;

  @override
  Widget build(BuildContext context) {
    final display = ProductDisplay.of(product, api.imageUrl(product) ?? '');
    final productId = int.tryParse('${product['id']}');

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImage(url: display.imageUrl, fit: BoxFit.cover),
                    if (!display.inStock)
                      const Positioned(
                        left: 8,
                        top: 8,
                        child: _SoldOutBadge(),
                      ),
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
                        onPressed: productId == null ? null : () async {
                          try {
                            await api.addWishlistItem(productId);
                            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to wishlist')));
                          } catch (error) {
                            if (!context.mounted) return;
                            final needsSignIn = error is DioException && error.response?.statusCode == 401;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(needsSignIn ? 'Sign in to save favorites' : 'Could not save this item'),
                              action: needsSignIn && onSignInTap != null ? SnackBarAction(label: 'Sign in', onPressed: onSignInTap!) : null,
                            ));
                          }
                        },
                        icon: const Icon(Icons.favorite_border_rounded, size: 17),
                        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text('${product['name'] ?? 'Product'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ProductPriceText(display: display, size: 13),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: productId == null || !display.inStock ? null : () async {
                try {
                  await api.addCartItem(productId);
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
                } catch (_) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not add this item')));
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(display.inStock ? Icons.add_shopping_cart_rounded : Icons.remove_shopping_cart_outlined, size: 17),
                  const SizedBox(width: 6),
                  Text(display.inStock ? 'Add' : 'Out of stock'),
                ],
              ),
            ),
          ),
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
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)]),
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
      decoration: BoxDecoration(color: const Color(0xFFB42318), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)]),
      child: Text('−$percent%', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}

class _ShopMessage extends StatelessWidget {
  const _ShopMessage({required this.icon, required this.title, required this.message, this.action, this.onAction});

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 42),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.secondaryColor)),
            if (action != null) ...[
              const SizedBox(height: 10),
              TextButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}