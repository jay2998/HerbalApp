import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_client.dart';

class OrderLookup {
  const OrderLookup({required this.orderId, required this.token});

  final int orderId;
  final String token;
}

/// Guest-friendly returns. A visitor proves they own an order with its number
/// and email; the returned token is then used as `X-Return-Lookup` for that
/// order. Following a single return additionally needs its own access token.
class ReturnsApi {
  ReturnsApi() : _dio = AppApiClient().dio;

  final Dio _dio;

  Future<OrderLookup> lookup(String orderId, String email) async {
    final response = await _dio.post('/returns/lookup', data: {'order_id': orderId, 'email': email});
    final data = _unwrapObject(response.data);
    return OrderLookup(
      orderId: int.tryParse('${data['orderId'] ?? ''}') ?? 0,
      token: '${data['token'] ?? ''}',
    );
  }

  Future<Map<String, dynamic>> eligibility(int orderId, {String? lookupToken}) async {
    final response = await _dio.get('/returns/order/$orderId', options: _lookupOptions(lookupToken));
    return _unwrapObject(response.data);
  }

  Future<Map<String, dynamic>> create(
    int orderId, {
    required String lookupToken,
    required List<Map<String, dynamic>> items,
    String? note,
    List<String> photoPaths = const [],
  }) async {
    final form = FormData.fromMap({
      'items': jsonEncode(items),
      'refund_method': 'original',
      if (note != null && note.trim().isNotEmpty) 'customer_note': note.trim(),
      if (photoPaths.isNotEmpty)
        'photos': [for (final path in photoPaths) await MultipartFile.fromFile(path)],
    });
    final response = await _dio.post('/returns/order/$orderId', data: form, options: _lookupOptions(lookupToken));
    return _unwrapObject(response.data);
  }

  Future<Map<String, dynamic>> get(String rma, {String? accessToken}) async {
    final response = await _dio.get('/returns/$rma', options: _tokenOptions(accessToken));
    return _unwrapObject(response.data);
  }

  Future<Map<String, dynamic>> addTracking(String rma, {String? accessToken, required String courier, required String tracking}) async {
    final response = await _dio.patch(
      '/returns/$rma/tracking',
      data: {'courier': courier, 'tracking': tracking},
      options: _tokenOptions(accessToken),
    );
    return _unwrapObject(response.data);
  }

  Future<Map<String, dynamic>> cancel(String rma, {String? accessToken}) async {
    final response = await _dio.patch('/returns/$rma/cancel', options: _tokenOptions(accessToken));
    return _unwrapObject(response.data);
  }

  Options? _lookupOptions(String? lookupToken) =>
      lookupToken == null || lookupToken.isEmpty ? null : Options(headers: {'X-Return-Lookup': lookupToken});

  Options? _tokenOptions(String? accessToken) =>
      accessToken == null || accessToken.isEmpty ? null : Options(headers: {'X-Return-Token': accessToken});

  Map<String, dynamic> _unwrapObject(dynamic responseData) {
    final data = responseData is Map ? responseData['data'] : responseData;
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }
}