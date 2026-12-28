import 'package:dio/dio.dart';

import '../endpoints.dart';

/// Never log request bodies, tokens or signed playback URLs.
abstract final class DioClient {
  static Dio create() => Dio(
    BaseOptions(
      baseUrl: Endpoints.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 25),
      followRedirects: false,
      headers: {'Accept': 'application/json'},
    ),
  );
}
