import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../endpoints.dart';
import 'api_log_interceptor.dart';

abstract final class DioClient {
  static const _logsEnabled = bool.fromEnvironment(
    'API_LOGS',
    defaultValue: true,
  );

  static Dio create() {
    final dio = Dio(
      BaseOptions(
        baseUrl: Endpoints.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25),
        followRedirects: false,
        headers: {'Accept': 'application/json'},
      ),
    );
    // Register first so token expiration and the refreshed retry are visible.
    // Profile/release builds never install the logger.
    if (kDebugMode && _logsEnabled) {
      dio.interceptors.add(ApiLogInterceptor());
    }
    return dio;
  }
}
