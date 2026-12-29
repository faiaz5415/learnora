import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../exception_handler/api_exception.dart';

/// Development diagnostics only. Never prints headers, raw URLs, credentials,
/// arbitrary free text, or binary data. The logger cannot change API behavior.
final class ApiLogInterceptor extends Interceptor {
  ApiLogInterceptor({void Function(String message)? output})
    : _output = output ?? ((message) => debugPrint(message));

  final void Function(String message) _output;
  static int _sequence = 0;
  static const _idKey = 'learnora.log.id';
  static const _timerKey = 'learnora.log.timer';
  static const _terminalKey = 'learnora.log.finished';
  static const _redacted = '[REDACTED]';

  static const _safeTextKeys = {
    'role',
    'status',
    'type',
    'level',
    'category',
    'currency',
    'provider',
    'hlsstatus',
    'method',
    'sort',
    'direction',
    'field',
    'entity',
    'operation',
  };

  static const _safeNumberKeys = {
    'page',
    'limit',
    'offset',
    'total',
    'totalpages',
    'count',
    'price',
    'amount',
    'rating',
    'ratingaverage',
    'ratingcount',
    'studentcount',
    'lessoncount',
    'completedlessons',
    'position',
    'positionseconds',
    'totallessons',
    'durationseconds',
    'resumeatseconds',
    'progress',
    'completionpercent',
    'score',
    'maxscore',
    'percent',
    'rev',
    'unreadcount',
    'courses',
    'publishedcourses',
    'students',
    'enrollments',
    'revenue',
    'averagerating',
    'submissionstograde',
    'statuscode',
    'size',
    'filesize',
    'bytes',
    'attempts',
    'maxattempts',
  };

  static final _safeIdentifier = RegExp(r'^[A-Za-z][A-Za-z0-9_. -]{0,63}$');
  static final _safeErrorCode = RegExp(r'^[A-Z][A-Z0-9_]{0,63}$');

  String _endpoint(RequestOptions options) {
    // Query parameters and fragments are never included in the URL.
    final path = options.uri.path.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '');
    return path.length > 200 ? '${path.substring(0, 200)}...' : path;
  }

  Object? _sanitize(
    Object? value, {
    String key = '',
    String parent = '',
    int depth = 0,
    required List<int> budget,
  }) {
    if (budget[0]-- <= 0) return '[LOG LIMIT]';
    final normalized = key.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
    if (normalized.contains('token') ||
        normalized.contains('password') ||
        normalized.contains('secret') ||
        normalized.contains('authorization') ||
        normalized.contains('cookie') ||
        normalized.contains('credential') ||
        normalized.contains('signature') ||
        normalized.contains('email') ||
        normalized.contains('phone') ||
        normalized.contains('url') ||
        normalized.contains('uri') ||
        normalized.contains('address') ||
        normalized.contains('sessionid') ||
        normalized == 'cursor' ||
        normalized == 'otp' ||
        normalized == 'pin' ||
        normalized == 'apikey' ||
        normalized == 'code' && parent != 'error') {
      return _redacted;
    }
    if (value == null || value is bool) return value;
    if (depth >= 7) return '[DEPTH LIMIT]';
    if (value is FormData) {
      return {'formFields': value.fields.length, 'files': value.files.length};
    }
    if (value is Uint8List) return '[BINARY: ${value.length} bytes]';
    if (value is Stream) return '[STREAM]';
    if (value is Map) {
      final result = <String, Object?>{};
      for (final entry in value.entries.take(30)) {
        if (budget[0] <= 0) break;
        final field = entry.key;
        // Do not print arbitrary dynamic keys, which could themselves be secrets.
        if (field is! String || !_safeIdentifier.hasMatch(field)) continue;
        result[field] = _sanitize(
          entry.value,
          key: field,
          parent: normalized,
          depth: depth + 1,
          budget: budget,
        );
      }
      if (value.length > 30) result['...'] = '${value.length - 30} more fields';
      return result;
    }
    if (value is List) {
      return [
        for (final item in value.take(8))
          _sanitize(
            item,
            key: key,
            parent: parent,
            depth: depth + 1,
            budget: budget,
          ),
        if (value.length > 8) '[${value.length - 8} more items]',
      ];
    }
    if (value is num) {
      return _safeNumberKeys.contains(normalized) && value.isFinite
          ? value
          : _redacted;
    }
    if (value is String) {
      if (normalized == 'code' && parent == 'error') {
        return _safeErrorCode.hasMatch(value) ? value : _redacted;
      }
      if (_safeTextKeys.contains(normalized) &&
          _safeIdentifier.hasMatch(value)) {
        return value;
      }
      return _redacted;
    }
    return '[UNSUPPORTED DATA]';
  }

  String _pretty(Object? value) {
    final json = const JsonEncoder.withIndent(
      '  ',
    ).convert(_sanitize(value, budget: [160]));
    const maxChars = 3600;
    return json.length <= maxChars
        ? json
        : '${json.substring(0, maxChars)}\n... [LOG TRUNCATED]';
  }

  void _write(String heading, List<String> lines) {
    if (!kDebugMode) return;
    try {
      final buffer = StringBuffer('\u2554\u2550\u2550 $heading\n');
      for (final line in lines) {
        for (final part in line.split('\n')) {
          buffer.writeln('\u2551 $part');
        }
      }
      buffer.write('\u255A${List.filled(40, '\u2550').join()}');
      _output(buffer.toString());
    } on Object {
      // A broken debug sink must never interrupt a request.
    }
  }

  String _id(RequestOptions options) =>
      (options.extra[_idKey] as int?)?.toString().padLeft(3, '0') ?? '---';

  String _duration(RequestOptions options) {
    final timer = options.extra[_timerKey];
    if (timer is! Stopwatch) return 'unknown duration';
    timer.stop();
    return '${timer.elapsedMilliseconds} ms';
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    try {
      options.extra[_idKey] = ++_sequence;
      options.extra[_timerKey] = Stopwatch()..start();
      options.extra[_terminalKey] = false;
      _write('\u{1F535} API #${_id(options)} REQUEST', [
        '${options.method} ${_endpoint(options)}',
        if (options.extra['learnora.authRetried'] == true)
          'Retry after token refresh',
        if (options.queryParameters.isNotEmpty)
          'Query: ${_pretty(options.queryParameters)}',
        if (options.data != null) 'Body: ${_pretty(options.data)}',
      ]);
    } on Object {
      // Diagnostic formatting must not affect a production request.
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    try {
      final request = response.requestOptions;
      request.extra[_terminalKey] = true;
      final status = response.statusCode;
      final envelope = response.data;
      final ok =
          status != null &&
          status >= 200 &&
          status < 300 &&
          (status == 204 ||
              envelope is Map && envelope['success'] == true ||
              envelope is Uint8List &&
                  response.headers
                          .value('content-type')
                          ?.startsWith('application/pdf') ==
                      true);
      _write(
        '${ok ? '\u{1F7E2}' : '\u{1F534}'} API #${_id(request)} ${ok ? 'SUCCESS' : 'FAILED'}',
        [
          '${request.method} ${_endpoint(request)}',
          'HTTP ${status ?? 'unknown'} | ${_duration(request)}',
          'Response: ${response.data == null ? '(no body)' : _pretty(response.data)}',
        ],
      );
    } on Object {
      // Never change server response behavior.
    }
    handler.next(response);
  }

  /// ApiAccess calls this only if another interceptor rejected the request
  /// before Dio dispatched an error callback to this logger.
  void logUnreportedError(DioException err) {
    if (err.requestOptions.extra[_terminalKey] != true) _logError(err);
  }

  void logDecodeFailure(RequestOptions request, {String? field}) {
    try {
      _write('\u{1F534} API #${_id(request)} DECODE FAILED', [
        '${request.method} ${_endpoint(request)}',
        'Error: INVALID_RESPONSE (model decode)',
        if (field != null &&
            RegExp(r'^[A-Za-z][A-Za-z0-9_.]{0,95}$').hasMatch(field))
          'Invalid field: $field',
      ]);
    } on Object {
      // Diagnostic formatting cannot mask the original decode error.
    }
  }

  void _logError(DioException err) {
    try {
      final request = err.requestOptions;
      request.extra[_terminalKey] = true;
      final failure = ApiException.fromDio(err);
      final code = _safeErrorCode.hasMatch(failure.code)
          ? failure.code
          : _redacted;
      _write('\u{1F534} API #${_id(request)} FAILED', [
        '${request.method} ${_endpoint(request)}',
        'HTTP ${err.response?.statusCode ?? 'no response'} | ${_duration(request)}',
        'Error: $code (${err.type.name})',
        if (err.response?.data != null)
          'Response: ${_pretty(err.response?.data)}',
      ]);
    } on Object {
      // Never mask the original networking exception.
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _logError(err);
    handler.next(err);
  }
}
