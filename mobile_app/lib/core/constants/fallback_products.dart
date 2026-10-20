import '../api/storefront_api.dart';

/// Shared offline fallback catalog so both Home and Shop keep rendering
/// products when the backend is unreachable or returns an empty catalog.
const List<Map<String, dynamic>> kFallbackProducts = [
  {
    'id': 101,
    'name': 'Turmeric Herbal Capsules',
    'category_name': 'Herbal Care',
    'price': 450,
    'original_price': 550,
    'has_discount': true,
    'discount_percent': 18,
    'stock_quantity': 24,
    'image_url':
        'https://images.unsplash.com/photo-1606803767263-7a59931f7e34?auto=format&fit=crop&w=600&q=85',
  },
  {
    'id': 102,
    'name': 'Ashwagandha Wellness Tablets',
    'category_name': 'Vitamins',
    'price': 320,
    'original_price': 320,
    'has_discount': false,
    'discount_percent': 0,
    'stock_quantity': 48,
    'image_url':
        'https://images.unsplash.com/photo-1590284943151-80015e97e706?auto=format&fit=crop&w=600&q=85',
  },
  {
    'id': 103,
    'name': 'Neem & Tulsi Face Wash',
    'category_name': 'Personal Care',
    'price': 240,
    'original_price': 290,
    'has_discount': true,
    'discount_percent': 17,
    'stock_quantity': 12,
    'image_url':
        'https://images.unsplash.com/photo-1606039188281-8847963fcc3c?auto=format&fit=crop&w=600&q=85',
  },
  {
    'id': 104,
    'name': 'Amla Immunity Juice',
    'category_name': 'Herbal Care',
    'price': 180,
    'original_price': 180,
    'has_discount': false,
    'discount_percent': 0,
    'stock_quantity': 36,
    'image_url':
        'https://images.unsplash.com/photo-1611767798110-0771419758d8?auto=format&fit=crop&w=600&q=85',
  },
  {
    'id': 105,
    'name': 'Triphala Digestive Tablets',
    'category_name': 'Medicine',
    'price': 260,
    'original_price': 310,
    'has_discount': true,
    'discount_percent': 16,
    'stock_quantity': 20,
    'image_url':
        'https://images.unsplash.com/photo-1556228578-0d84b1a5e5e9?auto=format&fit=crop&w=600&q=85',
  },
  {
    'id': 106,
    'name': 'Brahmi Memory Booster',
    'category_name': 'Vitamins',
    'price': 390,
    'original_price': 390,
    'has_discount': false,
    'discount_percent': 0,
    'stock_quantity': 15,
    'image_url':
        'https://images.unsplash.com/photo-1623513918905-083822c2c8f9?auto=format&fit=crop&w=600&q=85',
  },
];

/// Loads products via [api], falling back to [kFallbackProducts] whenever the
/// backend is unreachable or returns nothing. The returned future never
/// completes with an error. Pass [onFallback] to be notified when fallback is
/// used so the page can show an offline banner.
Future<List<Map<String, dynamic>>> loadProductsOrFallback(
  StorefrontApi api, {
  int limit = 100,
  Duration timeout = const Duration(seconds: 15),
  void Function()? onFallback,
}) async {
  try {
    final products = await api.getProducts(limit: limit).timeout(timeout);
    if (products.isNotEmpty) return products;
  } catch (_) {
    // fall through to fallback
  }
  onFallback?.call();
  return List<Map<String, dynamic>>.from(kFallbackProducts);
}
