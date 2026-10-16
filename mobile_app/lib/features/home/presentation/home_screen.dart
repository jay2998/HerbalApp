import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/api/storefront_api.dart';
import '../../../core/constants/showcase_categories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/product_display.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onMenuTap, this.onShopTap, this.onContactTap, this.onWishlistTap, this.onCartTap, this.onAccountTap, this.tabRefresh});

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

class _HomeScreenState extends State<HomeScreen> {
  final StorefrontApi _api = StorefrontApi();
  late Future<List<Map<String, dynamic>>> _productsFuture;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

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
        leading: IconButton(
          tooltip: 'Open menu',
          onPressed: widget.onMenuTap,
          icon: const Icon(Icons.menu_rounded),
        ),
        title: const BrandMark(iconSize: 32, textSize: 18),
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
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () async {
          setState(() => _loadContent());
          await _productsFuture;
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Row(
              children: [
                const Icon(Icons.spa_outlined, color: AppTheme.primaryColor, size: 19),
                const SizedBox(width: 8),
                Text(
                  'HERBAL WELLNESS & EVERYDAY CARE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.secondaryColor,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _WelcomeBanner(onTap: widget.onShopTap),
            const SizedBox(height: 14),
            _SupportBanner(onTap: widget.onContactTap),
            const SizedBox(height: 26),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                return _TopCategoriesSection(
                  products: snapshot.data ?? const [],
                  onTap: widget.onShopTap,
                );
              },
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search products',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            const _SectionHeading(title: 'Featured products', action: 'Shop all'),
            const SizedBox(height: 12),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return _MessagePanel(
                    icon: Icons.cloud_off_outlined,
                    title: 'Products are unavailable right now',
                    subtitle: 'Check your connection and try again.',
                    actionLabel: 'Try again',
                    onAction: () => setState(_loadContent),
                  );
                }

                final allProducts = snapshot.data ?? const [];
                if (allProducts.isEmpty) {
                  return _MessagePanel(
                    icon: Icons.inventory_2_outlined,
                    title: 'No products available yet',
                    subtitle: 'New essentials will appear here as they are added to the shop.',
                    actionLabel: 'Visit the shop',
                    onAction: widget.onShopTap,
                  );
                }
                final products = allProducts.where((product) {
                  return '${product['name'] ?? ''}'.toLowerCase().contains(_searchQuery);
                }).toList();
                if (products.isEmpty) {
                  return _MessagePanel(
                    icon: Icons.search_off_rounded,
                    title: 'No matching products',
                    subtitle: 'Try another search term.',
                    actionLabel: 'Clear search',
                    onAction: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  );
                }

                return SizedBox(
                  height: 244,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => _ProductCard(
                      api: _api,
                      product: products[index],
                      onSignInTap: widget.onAccountTap,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 176),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A little care goes a long way.',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Explore herbal wellness and everyday health essentials.',
                  style: TextStyle(color: Colors.white70, height: 1.4),
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: onTap,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.secondaryColor,
                    backgroundColor: AppTheme.pageBackground,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: const Text('Explore shop'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.local_florist_rounded, color: Colors.white70, size: 58),
        ],
      ),
    );
  }
}

class _SupportBanner extends StatelessWidget {
  const _SupportBanner({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: AppTheme.pageBackground, shape: BoxShape.circle),
                child: const Icon(Icons.support_agent_rounded, color: AppTheme.primaryColor),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Need a little help?', style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 3),
                    Text('Talk to our friendly support team', style: TextStyle(color: AppTheme.secondaryColor, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.secondaryColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.action});

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        Text(action, style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w600, fontSize: 12)),
      ],
    );
  }
}

class _ShowcaseEntry {
  const _ShowcaseEntry({required this.name, required this.image, required this.icon, required this.subtitle});

  final String name;
  final String image;
  final IconData icon;
  final String subtitle;
}

class _TopCategoriesSection extends StatelessWidget {
  const _TopCategoriesSection({required this.products, this.onTap});

  final List<Map<String, dynamic>> products;
  final VoidCallback? onTap;

  static String _nameOf(Map<String, dynamic> product) =>
      '${product['category_name'] ?? product['category'] ?? ''}'.trim();

  @override
  Widget build(BuildContext context) {
    final names = <String>{for (final product in products) _nameOf(product)}
        .where((name) => name.isNotEmpty)
        .take(kShowcaseCategories.length)
        .toList();

    final entries = <_ShowcaseEntry>[
      if (names.isEmpty)
        for (final category in kShowcaseCategories)
          _ShowcaseEntry(
            name: category.name,
            image: category.image,
            icon: category.icon,
            subtitle: 'Explore essentials',
          )
      else
        for (var index = 0; index < names.length; index++)
          _ShowcaseEntry(
            name: names[index],
            image: kShowcaseCategories[index % kShowcaseCategories.length].image,
            icon: kShowcaseCategories[index % kShowcaseCategories.length].icon,
            subtitle: '${products.where((product) => _nameOf(product) == names[index]).length} items',
          ),
    ];

    return Column(
      children: [
        Text(
          'A LITTLE SOMETHING FOR EVERY ROUTINE',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.secondaryColor,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Top Categories',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, index) => _ShowcaseCategoryCard(entry: entries[index], onTap: onTap),
        ),
        const SizedBox(height: 26),
      ],
    );
  }
}

class _ShowcaseCategoryCard extends StatelessWidget {
  const _ShowcaseCategoryCard({required this.entry, this.onTap});

  final _ShowcaseEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF0F8F5),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 62,
                height: 62,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipOval(
                      child: ColoredBox(
                        color: Colors.white,
                        child: Image.network(
                          entry.image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(entry.icon, color: AppTheme.primaryColor, size: 26),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -3,
                      child: Container(
                        width: 25,
                        height: 25,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Icon(entry.icon, color: AppTheme.primaryColor, size: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                entry.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                entry.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: Color(0xFF7B948B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.api, required this.product, this.onSignInTap});

  final StorefrontApi api;
  final Map<String, dynamic> product;
  final VoidCallback? onSignInTap;

  @override
  Widget build(BuildContext context) {
    final display = ProductDisplay.of(product, api.imageUrl(product) ?? '');
    final id = int.tryParse('${product['id']}');

    return Container(
      width: 174,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: SizedBox(
              height: 116,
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
                      onPressed: id == null ? null : () async {
                        try {
                          await api.addWishlistItem(id);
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
          const SizedBox(height: 9),
          Text('${product['name'] ?? 'Product'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Row(
            children: [
              Expanded(child: ProductPriceText(display: display, size: 13)),
              const SizedBox(width: 4),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(68, 36),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: (id == null || !display.inStock) ? null : () async {
                  try {
                    await api.addCartItem(id);
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
                  } catch (_) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not add this item')));
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(display.inStock ? Icons.add_shopping_cart_rounded : Icons.remove_shopping_cart_outlined, size: 15),
                    const SizedBox(width: 4),
                    Text(display.inStock ? 'Add' : 'Out', style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ],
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

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({required this.icon, required this.title, required this.subtitle, required this.actionLabel, this.onAction});

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 32),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.secondaryColor, fontSize: 13)),
          const SizedBox(height: 10),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}