import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/api/storefront_api.dart';
import '../../../core/storage/app_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/login_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key, this.onMenuTap, this.onShopTap});

  final VoidCallback? onMenuTap;
  final VoidCallback? onShopTap;

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  final StorefrontApi _api = StorefrontApi();
  late Future<_WishlistData> _wishlistFuture;

  @override
  void initState() {
    super.initState();
    _wishlistFuture = _loadWishlist();
  }

  Future<_WishlistData> _loadWishlist() async {
    if (await AppStorage.readToken() == null) return const _WishlistData(signedIn: false, products: []);
    try {
      return _WishlistData(signedIn: true, products: await _api.getWishlist());
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) return const _WishlistData(signedIn: false, products: []);
      rethrow;
    }
  }

  void _reload() => setState(() => _wishlistFuture = _loadWishlist());

  Future<void> _signIn() async {
    final signedIn = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
    if (signedIn == true && mounted) _reload();
  }

  Future<void> _remove(int productId) async {
    try {
      await _api.removeWishlistItem(productId);
      _reload();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not remove this item')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Open menu', onPressed: widget.onMenuTap, icon: const Icon(Icons.menu_rounded)),
        title: const Text('Wishlist'),
      ),
      body: FutureBuilder<_WishlistData>(
        future: _wishlistFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) {
            return _WishlistMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Wishlist is unavailable right now',
              message: 'Check your connection and try again.',
              action: 'Try again',
              onAction: _reload,
            );
          }

          final data = snapshot.data ?? const _WishlistData(signedIn: false, products: []);
          if (!data.signedIn) {
            return _WishlistMessage(
              icon: Icons.favorite_border_rounded,
              title: 'Sign in to view your wishlist',
              message: 'Save your favorite essentials and find them here anytime.',
              action: 'Sign in',
              onAction: _signIn,
            );
          }
          if (data.products.isEmpty) {
            return _WishlistMessage(
              icon: Icons.favorite_border_rounded,
              title: 'Your wishlist is empty',
              message: 'Save products you love and they will appear here.',
              action: 'Explore the shop',
              onAction: widget.onShopTap,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            itemCount: data.products.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _WishlistProduct(
              api: _api,
              product: data.products[index],
              onRemove: () {
                final id = int.tryParse('${data.products[index]['id']}');
                if (id != null) _remove(id);
              },
            ),
          );
        },
      ),
    );
  }
}

class _WishlistData {
  const _WishlistData({required this.signedIn, required this.products});

  final bool signedIn;
  final List<Map<String, dynamic>> products;
}

class _WishlistProduct extends StatelessWidget {
  const _WishlistProduct({required this.api, required this.product, required this.onRemove});

  final StorefrontApi api;
  final Map<String, dynamic> product;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final image = api.imageUrl(product);
    final id = int.tryParse('${product['id']}');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 72,
              height: 72,
              color: AppTheme.pageBackground,
              child: image == null
                  ? const Icon(Icons.spa_outlined, color: AppTheme.primaryColor)
                  : Image.network(image, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.spa_outlined, color: AppTheme.primaryColor)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${product['name'] ?? 'Product'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text('PKR ${product['price'] ?? '—'}', style: const TextStyle(color: AppTheme.secondaryColor, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: id == null ? null : () async {
                    try {
                      await api.addCartItem(id);
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
                    } catch (_) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not add this item')));
                    }
                  },
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
                  label: const Text('Add to cart'),
                ),
              ],
            ),
          ),
          IconButton(tooltip: 'Remove from wishlist', onPressed: onRemove, icon: const Icon(Icons.favorite_rounded, color: AppTheme.primaryColor)),
        ],
      ),
    );
  }
}

class _WishlistMessage extends StatelessWidget {
  const _WishlistMessage({required this.icon, required this.title, required this.message, required this.action, this.onAction});

  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppTheme.primaryColor, size: 46),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.secondaryColor)),
              const SizedBox(height: 12),
              FilledButton(onPressed: onAction, child: Text(action)),
            ],
          ),
        ),
      );
}