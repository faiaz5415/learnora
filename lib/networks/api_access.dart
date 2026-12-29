import 'package:dio/dio.dart';
import 'exception_handler/api_exception.dart';
import 'dio/api_log_interceptor.dart';

/// Handles the documented response envelope and no-content responses.
class ApiAccess {
  ApiAccess(this.dio);
  final Dio dio;

  Future<T> request<T>({
    required String method,
    required String path,
    required T Function(Object? data) decode,
    T Function(Object? data, Object? meta)? decodeWithMeta,
    Object? body,
    Map<String, dynamic>? query,
    Options? options,
    CancelToken? cancelToken,
    int? expectedStatus,
    void Function(int, int)? onSendProgress,
  }) async {
    Response<Object?>? received;
    try {
      final response = await dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
        options: (options ?? Options()).copyWith(method: method),
      );
      received = response;
      if (expectedStatus != null && response.statusCode != expectedStatus) {
        final failure = ApiException.fromResponse(response);
        if (failure != null) throw failure;
        throw const FormatException('Unexpected HTTP success status');
      }
      if (response.statusCode == 204) return decode(null);
      final envelope = response.data;
      if (envelope is Map && envelope['success'] == true) {
        return decodeWithMeta == null
            ? decode(envelope['data'])
            : decodeWithMeta(envelope['data'], envelope['meta']);
      }
      final failure = ApiException.fromResponse(response);
      if (failure != null) throw failure;
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'The server returned an unexpected response.',
      );
    } on DioException catch (error) {
      for (final logger in dio.interceptors.whereType<ApiLogInterceptor>()) {
        logger.logUnreportedError(error);
      }
      throw ApiException.fromDio(error);
    } on TypeError {
      if (received != null) _logDecodeFailure(received.requestOptions);
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'The server returned an unexpected response.',
      );
    } on ApiModelDecodeException catch (error) {
      if (received != null) {
        _logDecodeFailure(received.requestOptions, field: error.field);
      }
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'The server returned an unexpected response.',
      );
    } on FormatException {
      if (received != null) _logDecodeFailure(received.requestOptions);
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'The server returned an unexpected response.',
      );
    }
  }

  void _logDecodeFailure(RequestOptions options, {String? field}) {
    for (final logger in dio.interceptors.whereType<ApiLogInterceptor>()) {
      logger.logDecodeFailure(options, field: field);
    }
  }
}
