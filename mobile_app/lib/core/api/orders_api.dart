import 'package:dio/dio.dart';

import 'api_client.dart';

/// Customer order history. Every route here needs a signed-in customer, so a
/// 401 means the session expired rather than that the list is empty.
class OrdersApi {
  OrdersApi() : _dio = AppApiClient().dio;

  final Dio _dio;

  Future<List<Map<String, dynamic>>> list() async {
    final response = await _dio.get('/orders');
    return _unwrapList(response.data);
  }

  Future<Map<String, dynamic>> getOne(String id) async {
    final response = await _dio.get('/orders/$id');
    return _unwrapObject(response.data);
  }

  Future<void> cancel(String id) async {
    await _dio.patch('/orders/$id/cancel');
  }

  List<Map<String, dynamic>> _unwrapList(dynamic responseData) {
    final data = responseData is Map ? responseData['data'] : responseData;
    if (data is! List) return const [];
    return data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Map<String, dynamic> _unwrapObject(dynamic responseData) {
    final data = responseData is Map ? responseData['data'] : responseData;
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }
}