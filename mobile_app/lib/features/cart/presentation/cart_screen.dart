import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/storefront_api.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.onMenuTap, this.onShopTap});

  final VoidCallback? onMenuTap;
  final VoidCallback? onShopTap;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final StorefrontApi _api = StorefrontApi();
  late Future<List<Map<String, dynamic>>> _cartFuture;

  @override
  void initState() {
    super.initState();
    _cartFuture = _api.getCart();
  }

  void _reload() => setState(() => _cartFuture = _api.getCart());

  /// Awaits the in-flight request so pull-to-refresh shows its spinner until
  /// the cart has actually been reloaded.
  Future<void> _waitForCart() async {
    try {
      await _cartFuture;
    } catch (_) {
      // Failures surface through the FutureBuilder's retry panel.
    }
  }

  Future<void> _changeQuantity(int itemId, int quantity) async {
    try {
      await _api.updateCartItem(itemId, quantity);
      _reload();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not update quantity')));
    }
  }

  Future<void> _removeItem(int itemId) async {
    try {
      await _api.removeCartItem(itemId);
      _reload();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not remove item')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Open menu', onPressed: widget.onMenuTap, icon: const Icon(Icons.menu_rounded)),
        title: const Text('Cart'),
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () async {
          _reload();
          await _waitForCart();
        },
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _cartFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _CartStateMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Cart is unavailable right now',
              message: 'Check your connection and try again.',
              action: 'Try again',
              onAction: _reload,
            );
          }

          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return _CartStateMessage(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Explore the shop and add something for your everyday routine.',
              action: 'Continue shopping',
              onAction: widget.onShopTap,
            );
          }

          final subtotal = items.fold<double>(0, (sum, item) {
            final price = double.tryParse('${item['price']}') ?? 0;
            final quantity = int.tryParse('${item['quantity']}') ?? 0;
            return sum + price * quantity;
          });

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _CartItemTile(
                      api: _api,
                      item: item,
                      onDecrease: () => _changeQuantity(int.parse('${item['id']}'), (int.tryParse('${item['quantity']}') ?? 1) - 1),
                      onIncrease: () => _changeQuantity(int.parse('${item['id']}'), (int.tryParse('${item['quantity']}') ?? 0) + 1),
                      onRemove: () => _removeItem(int.parse('${item['id']}')),
                    );
                  },
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal', style: TextStyle(color: AppTheme.secondaryColor)),
                        Text('PKR ${subtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Delivery calculated at checkout', style: TextStyle(color: AppTheme.secondaryColor, fontSize: 12)),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => launchUrl(Uri.parse('$kStorefrontUrl/checkout'), mode: LaunchMode.externalApplication),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        child: const Text('Checkout'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({required this.api, required this.item, required this.onDecrease, required this.onIncrease, required this.onRemove});

  final StorefrontApi api;
  final Map<String, dynamic> item;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final image = api.imageUrl(item);
    final quantity = int.tryParse('${item['quantity']}') ?? 1;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 66,
              height: 66,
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
                Text('${item['name'] ?? 'Product'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text('PKR ${item['price'] ?? '—'}', style: const TextStyle(color: AppTheme.secondaryColor, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    IconButton(onPressed: onDecrease, icon: const Icon(Icons.remove_circle_outline), visualDensity: VisualDensity.compact),
                    Text('$quantity', style: const TextStyle(fontWeight: FontWeight.w600)),
                    IconButton(onPressed: onIncrease, icon: const Icon(Icons.add_circle_outline), visualDensity: VisualDensity.compact),
                  ],
                ),
              ],
            ),
          ),
          IconButton(tooltip: 'Remove item', onPressed: onRemove, icon: const Icon(Icons.close_rounded, size: 20)),
        ],
      ),
    );
  }
}

class _CartStateMessage extends StatelessWidget {
  const _CartStateMessage({required this.icon, required this.title, required this.message, required this.action, this.onAction});

  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 48),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.secondaryColor)),
            const SizedBox(height: 12),
            TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
