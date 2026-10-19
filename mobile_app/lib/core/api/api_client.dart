import 'package:dio/dio.dart';

import '../constants/app_constants.dart';
import '../storage/app_storage.dart';

class AppApiClient {
  factory AppApiClient() => _instance;

  AppApiClient._internal() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final guestCartId = await AppStorage.readOrCreateGuestCartId();
          options.headers['X-Guest-Cart'] = guestCartId;

          final token = await AppStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          if (error.response?.statusCode == 401) {
            await AppStorage.clearToken();
          }
          return handler.next(error);
        },
      ),
    );
  }

  static final AppApiClient _instance = AppApiClient._internal();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: kApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      contentType: 'application/json',
    ),
  );

  Dio get dio => _dio;
}
