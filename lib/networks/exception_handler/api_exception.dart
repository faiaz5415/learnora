import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

final class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.requestId,
    this.details,
    this.retryAfterSeconds,
  });

  final String code;
  final String message;
  final int? statusCode;
  final String? requestId;
  final Object? details;
  final int? retryAfterSeconds;

  /// Field-level validation errors supplied by the documented API envelope.
  Map<String, String> get fieldErrors {
    final entries = details;
    if (entries is! List) return const {};
    final fields = <String, String>{};
    for (final entry in entries.whereType<Map>()) {
      final field = entry['field'];
      final message = entry['message'];
      if (field is String && message is String && message.trim().isNotEmpty) {
        fields[field] = message;
      }
    }
    return Map.unmodifiable(fields);
  }

  static ApiException? fromResponse(Response<dynamic> response) {
    var body = response.data;
    if (body is Uint8List && body.length <= 65536) {
      try {
        body = jsonDecode(utf8.decode(body));
      } on FormatException {
        return null;
      }
    }
    if (body is! Map || body['error'] is! Map) return null;
    final error = body['error'] as Map;
    final requestId = error['requestId'];
    return ApiException(
      code: error['code'] is String ? error['code'] as String : 'API_ERROR',
      message: error['message'] is String
          ? error['message'] as String
          : 'Something went wrong. Please try again.',
      statusCode: response.statusCode,
      requestId: requestId is String ? requestId : null,
      details: error['details'],
      retryAfterSeconds: _retryAfter(response),
    );
  }

  static int? _retryAfter(Response<dynamic>? response) {
    final header = response?.headers.value('retry-after');
    final seconds = int.tryParse(header ?? '');
    return seconds != null && seconds >= 0 ? seconds : null;
  }

  factory ApiException.fromDio(DioException exception) {
    if (exception.error is ApiException) return exception.error as ApiException;
    final response = exception.response;
    if (response != null) {
      final envelope = fromResponse(response);
      if (envelope != null) return envelope;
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
      _ => switch (response?.statusCode) {
        429 => ('RATE_LIMITED', 'Too many requests. Please wait.'),
        401 => ('UNAUTHORIZED', 'Please sign in again.'),
        403 => ('FORBIDDEN', 'You do not have permission for this action.'),
        404 => ('NOT_FOUND', 'The requested item is no longer available.'),
        _ => ('API_ERROR', 'Something went wrong. Please try again.'),
      },
    };
    return ApiException(
      code: code,
      message: message,
      statusCode: response?.statusCode,
      retryAfterSeconds: _retryAfter(response),
    );
  }

  @override
  String toString() => 'ApiException($code, status: $statusCode)';
}

/// Identifies a field from a model's fixed schema, never its raw value.
final class ApiModelDecodeException extends FormatException {
  const ApiModelDecodeException(this.field) : super('Invalid model field');

  final String field;
}
