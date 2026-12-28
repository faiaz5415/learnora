import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/networks/dio/api_log_interceptor.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _LogAdapter implements HttpClientAdapter {
  Object? body;
  int status = 200;
  DioExceptionType? failure;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (failure case final type?) {
      throw DioException(requestOptions: options, type: type);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Dio dio;
  late _LogAdapter adapter;
  late List<String> logs;

  setUp(() {
    logs = [];
    adapter = _LogAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter
      ..interceptors.add(ApiLogInterceptor(output: logs.add));
  });

  tearDown(() => dio.close(force: true));

  test(
    'logs requests and responses with matching IDs and redacts secrets',
    () async {
      adapter.body = {
        'success': true,
        'data': {
          'accessToken': 'private-access-token',
          'refresh_token': 'private-refresh-token',
          'user': {'email': 'private@example.test', 'role': 'student'},
          'playbackUrl':
              'https://example.test/media?signature=private-signature',
          'lessonCount': 12,
        },
      };

      await dio.post<dynamic>(
        '/auth/login',
        data: {'email': 'private@example.test', 'password': 'private-password'},
        options: Options(
          headers: {'Authorization': 'Bearer private-auth-header'},
        ),
        queryParameters: {'resetCode': 'private-query-code', 'page': 1},
      );

      expect(logs, hasLength(2));
      expect(logs.first, contains('POST /api/v1/auth/login'));
      expect(logs.first, contains('REQUEST'));
      expect(logs.last, contains('SUCCESS'));
      expect(logs.last, contains('HTTP 200'));
      expect(logs.last, contains('ms'));
      expect(logs.last, contains('"role": "student"'));
      expect(logs.last, contains('"lessonCount": 12'));
      final id = RegExp(r'API #(\d+)').firstMatch(logs.first)!.group(1);
      expect(logs.last, contains('API #$id'));
      expect(logs.join(), contains('[REDACTED]'));
      for (final secret in [
        'private-access-token',
        'private-refresh-token',
        'private@example.test',
        'private-password',
        'private-auth-header',
        'private-signature',
        'private-query-code',
      ]) {
        expect(logs.join(), isNot(contains(secret)));
      }
    },
  );

  test(
    'logs HTTP failure and API error code without private response text',
    () async {
      adapter.status = 401;
      adapter.body = {
        'success': false,
        'error': {
          'code': 'INVALID_CREDENTIALS',
          'message': 'private-user-message',
        },
      };
      await expectLater(
        dio.get<dynamic>('/courses'),
        throwsA(isA<DioException>()),
      );
      expect(logs.last, contains('FAILED'));
      expect(logs.last, contains('HTTP 401'));
      expect(logs.last, contains('INVALID_CREDENTIALS'));
      expect(logs.last, isNot(contains('private-user-message')));
    },
  );

  test('logs timeout without a server response', () async {
    adapter.failure = DioExceptionType.connectionTimeout;
    await expectLater(
      dio.get<dynamic>('/courses'),
      throwsA(isA<DioException>()),
    );
    expect(logs.last, contains('HTTP no response'));
    expect(logs.last, contains('TIMEOUT'));
  });

  test('marks a failed API envelope even when HTTP status is 200', () async {
    adapter.body = {
      'success': false,
      'error': {'code': 'API_ERROR'},
    };
    await dio.get<dynamic>('/courses');
    expect(logs.last, contains('FAILED'));
    expect(logs.last, contains('HTTP 200'));
  });

  test('bounds large response logs', () async {
    adapter.body = {
      'success': true,
      'data': List.generate(100, (i) => {'lessonCount': i}),
    };
    await dio.get<dynamic>('/courses');
    expect(logs.last, contains('92 more items'));
    expect(logs.last.length, lessThan(5000));
  });

  test('logs model decoding failure separately from HTTP success', () async {
    adapter.body = {'success': true, 'data': 'invalid-model'};
    await expectLater(
      ApiAccess(dio).request<int>(
        method: 'GET',
        path: '/courses',
        decode: (_) => throw const FormatException('private error details'),
      ),
      throwsA(isA<ApiException>()),
    );
    expect(logs.last, contains('DECODE FAILED'));
    expect(logs.last, contains('INVALID_RESPONSE'));
    expect(logs.join(), isNot(contains('private error details')));
  });

  test('logs a local rejection without changing its API error', () async {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(
            requestOptions: options,
            error: const ApiException(
              code: 'TOKEN_MISSING',
              message: 'Please sign in.',
            ),
          ),
        ),
      ),
    );
    await expectLater(
      ApiAccess(dio).request<void>(method: 'GET', path: '/me', decode: (_) {}),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'TOKEN_MISSING',
        ),
      ),
    );
    expect(logs.where((line) => line.contains('FAILED')), hasLength(1));
    expect(logs.last, contains('TOKEN_MISSING'));
  });
}
