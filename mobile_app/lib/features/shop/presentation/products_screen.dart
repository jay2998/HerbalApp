import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/api/storefront_api.dart';
import '../../../core/constants/fallback_products.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/animated_product_card.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../features/products/presentation/product_detail_screen.dart';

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
  String _selectedCategory = 'All';
  bool _offline = false;

  static const List<String> kCategories = [
    'All',
    'Herbal Care',
    'Medicine',
    'Vitamins',
    'Personal Care',
    'Health Devices',
    'Protection',
  ];

  @override
  void initState() {
    super.initState();
    // Assign synchronously: the first build reads `_productsFuture`, so it must
    // hold a value before any `await` runs. Falls back to offline products so
    // the shop never looks blank when the backend is unreachable.
    _productsFuture = loadProductsOrFallback(_api);
    widget.tabRefresh?.addListener(_loadContent);
  }

  @override
  void dispose() {
    widget.tabRefresh?.removeListener(_loadContent);
    _searchController.dispose();
    super.dispose();
  }

  void _loadContent() {
    if (!mounted) return;
    setState(() {
      _productsFuture = loadProductsOrFallback(_api, onFallback: () => setState(() => _offline = true));
    });
  }

  /// Awaits the in-flight request so pull-to-refresh shows its spinner until
  /// the catalog has actually been reloaded.
  Future<void> _waitForProducts() async {
    try {
      await _productsFuture;
    } catch (_) {
      // Failures surface through the FutureBuilder's retry panel.
    }
  }

  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> products) {
    return products.where((item) {
      final matchesQuery =
          '${item['name'] ?? ''}'.toLowerCase().contains(_query.trim().toLowerCase());
      final matchesCategory = _selectedCategory == 'All' ||
          '${item['category_name'] ?? item['category'] ?? ''}' == _selectedCategory;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  void _onProductTap(Map<String, dynamic> product) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProductDetailScreen(product: product),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Open menu',
          onPressed: widget.onMenuTap,
          icon: const Icon(Icons.menu_rounded),
        ),
        title: const Text('Shop'),
        centerTitle: false,
      ),
      body: CustomScrollView(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchHeaderDelegate(
              controller: _searchController,
              query: _query,
              onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                _SectionHeader(
                  title: 'Categories',
                  subtitle: 'Browse by wellness need.',
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 44,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: kCategories.length,
                    itemBuilder: (context, index) {
                      final category = kCategories[index];
                      final selected = _selectedCategory == category;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: FilterChip(
                          label: Text(category,
                              style: TextStyle(
                                color: selected ? Colors.white : AppTheme.secondaryColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              )),
                          selected: selected,
                          onSelected: (picked) => setState(() => _selectedCategory = category),
                          backgroundColor: Colors.white,
                          selectedColor: AppTheme.primaryColor,
                          checkmarkColor: Colors.white,
                          side: BorderSide(color: selected ? AppTheme.primaryColor : AppTheme.borderLight),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 22),
              ],
            ),
          ),
          if (_offline) ...[
            SliverToBoxAdapter(
              child: OfflineBanner(onRetry: _loadContent),
            ),
          ],
          SliverToBoxAdapter(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator()),
                  );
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

                final products = _filter(allProducts);
                if (products.isEmpty) {
                  return const _ShopMessage(
                    icon: Icons.search_off_rounded,
                    title: 'No matching products',
                    message: 'Try a different category or search.',
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: () async {
                    _loadContent();
                    await _waitForProducts();
                  },
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: products.length,
                    itemBuilder: (context, index) => AnimatedProductCard(
                      api: _api,
                      product: products[index],
                      heroTag: 'product-${products[index]['id']}',
                      onTap: () => _onProductTap(products[index]),
                      width: double.infinity,
                      onSignInTap: widget.onSignInTap,
                    ),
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

class _SearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  _SearchHeaderDelegate({
    required this.controller,
    required this.query,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;

  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 56;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppTheme.pageBackground,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: 'Search herbal products',
                hintStyle: TextStyle(color: AppTheme.mutedText, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.borderLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _SearchHeaderDelegate oldDelegate) =>
      oldDelegate.query != query || oldDelegate.controller != controller;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 0.2)),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                style: TextStyle(color: AppTheme.mutedText, fontSize: 12, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

class _ShopMessage extends StatelessWidget {
  const _ShopMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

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
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.mutedText)),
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
