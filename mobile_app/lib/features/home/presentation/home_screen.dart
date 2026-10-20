import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/api/storefront_api.dart';
import '../../../core/animation/app_animations.dart';
import '../../../core/constants/fallback_products.dart';
import '../../../core/constants/showcase_categories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/animated_product_card.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/hero_carousel.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../features/products/presentation/product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.onMenuTap,
    this.onShopTap,
    this.onContactTap,
    this.onWishlistTap,
    this.onCartTap,
    this.onAccountTap,
    this.tabRefresh,
  });

  final VoidCallback? onMenuTap;
  final VoidCallback? onShopTap;
  final VoidCallback? onContactTap;
  final VoidCallback? onWishlistTap;
  final VoidCallback? onCartTap;
  final VoidCallback? onAccountTap;
  final ValueListenable<int>? tabRefresh;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final StorefrontApi _api = StorefrontApi();
  late Future<List<Map<String, dynamic>>> _productsFuture;
  final TextEditingController _searchController = TextEditingController();
  final PageController _categoryPageController = PageController(initialPage: 0);
  String _searchQuery = '';
  int _categoryPage = 0;
  Timer? _categoryTimer;
  bool _offline = false;

  final List<Map<String, dynamic>> _heroBanners = const [
    {
      'image':
          'https://images.unsplash.com/photo-1556228578-0d84b1a5e5e9?auto=format&fit=crop&w=1200&q=85',
      'headline': 'Nature’s remedy, delivered.',
      'subhead': 'Pure herbal wellness for every season.',
      'buttonLabel': 'Shop herbal care',
    },
    {
      'image':
          'https://images.unsplash.com/photo-1623513918905-083822c2c8f9?auto=format&fit=crop&w=1200&q=85',
      'headline': 'Daily essentials, made gentle.',
      'subhead': 'Vitamins and supplements you can trust.',
      'buttonLabel': 'Explore vitamins',
    },
    {
      'image':
          'https://images.unsplash.com/photo-1516577106730-25f422bfb3c2?auto=format&fit=crop&w=1200&q=85',
      'headline': 'Personal care, naturally.',
      'subhead': 'Kind to skin, kind to the planet.',
      'buttonLabel': 'Browse personal care',
    },
  ];

  @override
  void initState() {
    super.initState();
    // Assign synchronously: the first build reads `_productsFuture`, so it must
    // hold a value before any `await` runs. Falls back to offline products so
    // the home page never looks blank when the backend is unreachable.
    _productsFuture = loadProductsOrFallback(_api, onFallback: () => setState(() => _offline = true));
    widget.tabRefresh?.addListener(_loadContent);
    _startCategoryCarousel();
  }

  @override
  void dispose() {
    _categoryTimer?.cancel();
    _categoryPageController.dispose();
    widget.tabRefresh?.removeListener(_loadContent);
    _searchController.dispose();
    super.dispose();
  }

  /// Fetches the catalog with an offline fallback so home never goes blank.
  void _loadContent() {
    if (!mounted) return;
    setState(() {
      _productsFuture = loadProductsOrFallback(_api, onFallback: () => setState(() => _offline = true));
    });
  }

  void _startCategoryCarousel() {
    _categoryTimer?.cancel();
    _categoryTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_categoryPage + 1) % kShowcaseCategories.length;
      setState(() => _categoryPage = next);
      if (_categoryPageController.hasClients) {
        _categoryPageController.animateToPage(
          next,
          duration: AppMotion.normal,
          curve: Curves.easeInOut,
        );
      }
    });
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
        centerTitle: true,
        title: const BrandMark(iconSize: 30, textSize: 16),
        actions: [
          IconButton(
            tooltip: 'Wishlist',
            onPressed: widget.onWishlistTap,
            icon: const Icon(Icons.favorite_border_rounded),
          ),
          IconButton(
            tooltip: 'Cart',
            onPressed: widget.onCartTap,
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () async {
          _loadContent();
          await _productsFuture;
        },
        child: CustomScrollView(
          slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchHeaderDelegate(
              controller: _searchController,
              query: _searchQuery,
              onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
              onShopTap: widget.onShopTap,
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 10),
                HeroCarousel(
                  items: _heroBanners
                      .map((banner) => HeroBanner(
                            image: banner['image'] as String,
                            headline: banner['headline'] as String,
                            subhead: banner['subhead'] as String?,
                            buttonLabel: banner['buttonLabel'] as String?,
                            onButtonTap: widget.onShopTap,
                          ))
                      .toList(),
                  height: 190,
                  onPageTap: (_) => widget.onShopTap?.call(),
                ),
                const SizedBox(height: 22),
                const _SectionHeader(
                  title: 'Shop by category',
                  subtitle: 'Find the right herbal essentials for your routine.',
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 150,
                  child: PageView.builder(
                    controller: _categoryPageController,
                    itemCount: kShowcaseCategories.length,
                    onPageChanged: (index) => setState(() => _categoryPage = index),
                    itemBuilder: (context, index) {
                      final category = kShowcaseCategories[index];
                      final active = index == _categoryPage;
                      return AnimatedContainer(
                        duration: AppMotion.normal,
                        curve: Curves.easeInOut,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        transform: Matrix4.translationValues(
                          active ? 0 : (index > _categoryPage ? 30 : -30),
                          0,
                          0,
                        ),
                        child: _CategoryCard(
                          category: category,
                          active: active,
                          onTap: () {
                            setState(() => _categoryPage = index);
                            widget.onShopTap?.call();
                          },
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
                  return _ProductStrip(
                    title: 'Featured products',
                    subtitle: 'Popular herbal essentials loved by our community.',
                    products: const [],
                    api: _api,
                    onShopTap: widget.onShopTap,
                    onProductTap: _onProductTap,
                    shimmer: true,
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: _MessagePanel(
                      icon: Icons.cloud_off_outlined,
                      title: 'Products are unavailable right now',
                      subtitle: 'Check your connection and try again.',
                      actionLabel: 'Try again',
                      onAction: _loadContent,
                    ),
                  );
                }

                final allProducts = snapshot.data ?? const [];
                if (allProducts.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: _MessagePanel(
                      icon: Icons.inventory_2_outlined,
                      title: 'No products available yet',
                      subtitle: 'New essentials will appear here as they are added to the shop.',
                      actionLabel: 'Visit the shop',
                      onAction: widget.onShopTap,
                    ),
                  );
                }

                final products = allProducts.where((product) {
                  return '${product['name'] ?? ''}'.toLowerCase().contains(_searchQuery);
                }).toList();
                if (products.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: _MessagePanel(
                      icon: Icons.search_off_rounded,
                      title: 'No matching products',
                      subtitle: 'Try another search term.',
                      actionLabel: 'Clear search',
                      onAction: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 26),
                  child: _ProductStrip(
                    title: 'Featured products',
                    subtitle: 'Popular herbal essentials loved by our community.',
                    products: products.take(8).toList(),
                    api: _api,
                    onShopTap: widget.onShopTap,
                    onProductTap: _onProductTap,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

}

class _SearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  _SearchHeaderDelegate({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onShopTap,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback? onShopTap;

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
          const SizedBox(width: 10),
          if (onShopTap != null)
            FilledButton(
              onPressed: onShopTap,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Shop', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _SearchHeaderDelegate oldDelegate) =>
      oldDelegate.query != query || oldDelegate.controller != controller;
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.active, required this.onTap});

  final ShowcaseCategory category;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.normal,
        curve: Curves.easeInOut,
        width: 150,
        decoration: BoxDecoration(
          color: active ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? AppTheme.primaryColor : AppTheme.borderLight),
          boxShadow: [
            BoxShadow(color: AppTheme.cardShadow, blurRadius: active ? 16 : 10, offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipOval(
              child: SizedBox.fromSize(
                size: const Size(56, 56),
                child: Image.network(category.image, fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: active ? Colors.white24 : Colors.white,
                      child: Icon(category.icon, color: active ? Colors.white : AppTheme.primaryColor, size: 26),
                    )),
              ),
            ),
            const SizedBox(height: 10),
            Text(category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active ? Colors.white : AppTheme.secondaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                )),
            const SizedBox(height: 3),
            if (!active)
              Text('Tap to explore',
                  style: TextStyle(color: AppTheme.mutedText.withValues(alpha: 0.7), fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _ProductStrip extends StatelessWidget {
  const _ProductStrip({
    required this.title,
    required this.subtitle,
    required this.products,
    required this.api,
    required this.onShopTap,
    required this.onProductTap,
    this.shimmer = false,
  });

  final String title;
  final String subtitle;
  final List<Map<String, dynamic>> products;
  final StorefrontApi api;
  final VoidCallback? onShopTap;
  final ValueChanged<Map<String, dynamic>> onProductTap;
  final bool shimmer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: 12),
        SizedBox(
          height: 260,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: shimmer ? 4 : products.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              if (shimmer) return const ProductShimmer();
              final product = products[index];
              return AnimatedProductCard(
                api: api,
                product: product,
                heroTag: 'product-${product['id']}',
                onTap: () => onProductTap(product),
                width: 170,
              );
            },
          ),
        ),
      ],
    );
  }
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

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderLight)),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 40),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.mutedText, fontSize: 13)),
          const SizedBox(height: 14),
          TextButton(onPressed: onAction, child: Text(actionLabel,
              style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
