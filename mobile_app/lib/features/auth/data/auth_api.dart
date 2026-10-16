import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';

class AuthApi {
  AuthApi() : _dio = AppApiClient().dio;

  final Dio _dio;

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post('/auth/login', data: {'email': email, 'password': password});
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> requestSignupCode({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post('/auth/signup/request-verification', data: {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'password': password,
    });
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> verifySignup(String email, String code) async {
    final response = await _dio.post('/auth/signup/verify', data: {'email': email, 'code': code});
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> currentUser() async {
    final response = await _dio.get('/auth/me');
    final data = _asMap(response.data);
    final user = data['user'] ?? (data['data'] is Map ? data['data']['user'] : null);
    return user is Map ? Map<String, dynamic>.from(user) : <String, dynamic>{};
  }

  Uri get googleAuthorizationUri => Uri.parse('${_dio.options.baseUrl.replaceFirst(RegExp(r'/+$'), '')}/auth/google');

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const FormatException('Unexpected authentication response');
  }
}