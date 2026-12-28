import 'package:dio/dio.dart';

final class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.requestId,
    this.details,
  });

  final String code;
  final String message;
  final int? statusCode;
  final String? requestId;
  final Object? details;

  factory ApiException.fromDio(DioException exception) {
    if (exception.error is ApiException) return exception.error as ApiException;
    final response = exception.response;
    final body = response?.data;
    if (body is Map && body['error'] is Map) {
      final error = body['error'] as Map;
      return ApiException(
        code: error['code'] is String ? error['code'] as String : 'API_ERROR',
        message: error['message'] is String
            ? error['message'] as String
            : 'Something went wrong. Please try again.',
        statusCode: response?.statusCode,
        requestId: error['requestId'] as String?,
        details: error['details'],
      );
    }
    final (String code, String message) = switch (exception.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => (
        'TIMEOUT',
        'The connection is slow. Please try again.',
      ),
      DioExceptionType.connectionError => (
        'NETWORK_ERROR',
        'Check your internet connection and try again.',
      ),
      DioExceptionType.cancel => ('CANCELLED', 'The request was cancelled.'),
      _ => ('API_ERROR', 'Something went wrong. Please try again.'),
    };
    return ApiException(
      code: code,
      message: message,
      statusCode: response?.statusCode,
    );
  }

  @override
  String toString() => 'ApiException($code, status: $statusCode)';
}
