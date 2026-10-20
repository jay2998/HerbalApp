import 'package:dio/dio.dart';

import 'api_client.dart';

class StorefrontApi {
  StorefrontApi() : _dio = AppApiClient().dio;

  final Dio _dio;

  // The API defaults to 20 per page; ask for its maximum so a grown catalog is
  // not silently truncated in the app.
  Future<List<Map<String, dynamic>>> getProducts({int limit = 100, int page = 1}) =>
      _getList('/products', queryParameters: {'limit': limit, 'page': page});

  Future<List<Map<String, dynamic>>> getCategories() => _getList('/categories');

  Future<List<Map<String, dynamic>>> getCart() => _getList('/cart');

  Future<List<Map<String, dynamic>>> getWishlist() => _getList('/wishlist');

  Future<void> addWishlistItem(int productId) async {
    await _dio.post('/wishlist', data: {'product_id': productId});
  }

  Future<void> removeWishlistItem(int productId) async {
    await _dio.delete('/wishlist/$productId');
  }

  Future<List<Map<String, dynamic>>> addCartItem(int productId, {int quantity = 1}) async {
    final response = await _dio.post('/cart/items', data: {
      'product_id': productId,
      'quantity': quantity,
    });
    return _unwrapList(response.data);
  }

  Future<List<Map<String, dynamic>>> updateCartItem(int itemId, int quantity) async {
    final response = await _dio.patch('/cart/items/$itemId', data: {
      'quantity': quantity,
    });
    return _unwrapList(response.data);
  }

  Future<List<Map<String, dynamic>>> removeCartItem(int itemId) async {
    final response = await _dio.delete('/cart/items/$itemId');
    return _unwrapList(response.data);
  }

  String? imageUrl(Map<String, dynamic> item) {
    final images = item['images'];
    final rawPath = (item['image_url'] ?? (images is List && images.isNotEmpty ? images.first : null))
        ?.toString()
        .trim();
    if (rawPath == null || rawPath.isEmpty) return null;

    final uri = Uri.tryParse(rawPath);
    if (uri != null && uri.hasScheme) return rawPath;
    return Uri.parse(_dio.options.baseUrl).resolve(rawPath).toString();
  }

  Future<List<Map<String, dynamic>>> _getList(String path, {Map<String, dynamic>? queryParameters}) async {
    final response = await _dio.get(path, queryParameters: queryParameters);
    return _unwrapList(response.data);
  }

  List<Map<String, dynamic>> _unwrapList(dynamic responseData) {
    final data = responseData is Map ? responseData['data'] : responseData;
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}