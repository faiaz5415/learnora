import 'package:dio/dio.dart';
import 'exception_handler/api_exception.dart';

/// Handles the documented response envelope and no-content responses.
class ApiAccess {
  ApiAccess(this.dio);
  final Dio dio;

  Future<T> request<T>({
    required String method,
    required String path,
    required T Function(Object? data) decode,
    Object? body,
    Map<String, dynamic>? query,
    Options? options,
  }) async {
    try {
      final response = await dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        options: (options ?? Options()).copyWith(method: method),
      );
      if (response.statusCode == 204) return decode(null);
      final envelope = response.data;
      if (envelope is Map && envelope['success'] == true) {
        return decode(envelope['data']);
      }
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'The server returned an unexpected response.',
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    } on FormatException {
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'The server returned an unexpected response.',
      );
    }
  }
}
