import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/data/auth_api.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/auth/repository/auth_repository.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';
import 'package:learnora/networks/exception_handler/api_feedback.dart';

class _ScriptedAdapter implements HttpClientAdapter {
  final paths = <String>[];
  final tokens = <Object?>[];
  bool expireFirstLogout = false;
  bool failLogout = false;
  bool revoked = false;
  int logoutCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    tokens.add(options.headers['Authorization']);
    if (options.path == '/auth/refresh') {
      return _json(200, {
        'success': true,
        'data': {
          'accessToken': 'renewed-fixture',
          'refreshToken': 'renewed-refresh-fixture',
          'accessTokenExpiresAt': DateTime.utc(2100).toIso8601String(),
          'sessionId': 'fixture-session',
        },
      });
    }
    logoutCalls++;
    if (failLogout) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    if (revoked || expireFirstLogout && logoutCalls == 1) {
      return _json(401, {
        'success': false,
        'error': {
          'code': revoked ? 'SESSION_REVOKED' : 'TOKEN_EXPIRED',
          'message': 'Session error',
        },
      });
    }
    return ResponseBody.fromString('', 204);
  }

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('invalid credentials never reveal which credential was incorrect', () {
    for (final serverMessage in [
      'Incorrect email',
      'Incorrect password',
      'Email or password is incorrect',
    ]) {
      expect(
        ApiFeedback.message(
          ApiException(
            code: 'INVALID_CREDENTIALS',
            message: serverMessage,
            statusCode: 401,
          ),
        ),
        'Email or password is incorrect',
      );
    }
  });

  test('validation feedback keeps server field errors', () {
    const error = ApiException(
      code: 'VALIDATION_ERROR',
      message: 'Some fields are invalid',
      statusCode: 422,
      details: [
        {'field': 'email', 'message': 'Invalid email address'},
        {
          'field': 'password',
          'message': 'Password must be at least 8 characters',
        },
      ],
    );
    expect(error.fieldErrors['email'], 'Invalid email address');
    expect(
      ApiFeedback.message(error),
      contains('email: Invalid email address'),
    );
    expect(
      ApiFeedback.message(error),
      contains('password: Password must be at least 8 characters'),
    );
  });

  test('rate limit response preserves Retry-After header', () {
    final request = RequestOptions(path: '/auth/login');
    final response = Response<dynamic>(
      requestOptions: request,
      statusCode: 429,
      headers: Headers.fromMap({
        'retry-after': ['42'],
      }),
      data: {
        'success': false,
        'error': {'code': 'RATE_LIMITED', 'message': 'Too many requests'},
      },
    );
    final error = ApiException.fromDio(
      DioException(
        requestOptions: request,
        response: response,
        type: DioExceptionType.badResponse,
      ),
    );
    expect(error.retryAfterSeconds, 42);
    expect(ApiFeedback.message(error), contains('42 seconds'));
  });

  test(
    'email taken, invalid reset code and optional service errors are distinct',
    () {
      expect(
        ApiFeedback.message(
          const ApiException(
            code: 'EMAIL_TAKEN',
            message: 'Email is already registered',
            statusCode: 409,
          ),
        ),
        'Email is already registered',
      );
      expect(
        ApiFeedback.message(
          const ApiException(
            code: 'CODE_INVALID',
            message: 'Code is invalid or expired',
            statusCode: 422,
          ),
        ),
        'Code is invalid or expired',
      );
      expect(
        ApiFeedback.message(
          const ApiException(
            code: 'FEATURE_NOT_CONFIGURED',
            message: 'SMTP unavailable',
            statusCode: 503,
          ),
        ),
        contains('not configured'),
      );
    },
  );

  group('logout', () {
    late SessionStore store;
    late _ScriptedAdapter adapter;
    late Dio dio;
    late AuthRepository repository;

    setUp(() async {
      FlutterSecureStorage.setMockInitialValues({});
      store = SessionStore(const FlutterSecureStorage());
      adapter = _ScriptedAdapter();
      dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
        ..httpClientAdapter = adapter;
      repository = AuthRepository(AuthApi(ApiAccess(dio)), store);
      await store.save(
        AuthSession(
          user: const AuthUser(
            id: 'fixture-user',
            name: 'Student',
            email: 'student@example.test',
            role: AppRole.student,
            isActive: true,
          ),
          accessToken: 'fixture-token',
          refreshToken: 'fixture-refresh',
          sessionId: 'fixture-session',
          accessTokenExpiresAt: DateTime.utc(2100),
        ),
      );
    });

    tearDown(() => dio.close(force: true));

    test('204 is successful and removes local session', () async {
      await repository.logout();
      expect(adapter.paths, ['/auth/logout']);
      expect(adapter.tokens.single, 'Bearer fixture-token');
      expect(store.current, isNull);
      expect(await store.restore(), isNull);
    });

    test('token expiration refreshes and retries logout once', () async {
      adapter.expireFirstLogout = true;
      await repository.logout();
      expect(adapter.paths, ['/auth/logout', '/auth/refresh', '/auth/logout']);
      expect(adapter.tokens.last, 'Bearer renewed-fixture');
      expect(store.current, isNull);
    });

    test('already revoked session is safe to sign out', () async {
      adapter.revoked = true;
      await repository.logout();
      expect(store.current, isNull);
    });

    test(
      'network error still clears local session but reports failed server logout',
      () async {
        adapter.failLogout = true;
        await expectLater(
          repository.logout(),
          throwsA(
            isA<ApiException>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
          ),
        );
        expect(store.current, isNull);
        expect(await store.restore(), isNull);
      },
    );
  });
}
