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
import 'package:learnora/networks/dio/auth_interceptor.dart';
import 'package:learnora/networks/dio/dio.dart';
import 'package:learnora/networks/endpoints.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

ResponseBody response(int status, Map<String, dynamic> body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

ResponseBody error(int status, String code) => response(status, {
  'success': false,
  'error': {'code': code, 'message': 'Test failure'},
});

class MockAdapter implements HttpClientAdapter {
  MockAdapter(this.handle);
  final Future<ResponseBody> Function(RequestOptions) handle;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handle(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SessionStore store;
  late Dio publicDio;
  late Dio protectedDio;
  late ApiAccess api;
  var refreshCalls = 0;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    store = SessionStore(const FlutterSecureStorage());
    await store.save(
      AuthSession(
        user: const AuthUser(
          id: 'u1',
          name: 'Test',
          email: 'test@example.test',
          role: AppRole.student,
          isActive: true,
        ),
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
        accessTokenExpiresAt: DateTime.utc(2030),
        sessionId: 's1',
      ),
    );
    refreshCalls = 0;
    publicDio = DioClient.create();
    publicDio.httpClientAdapter = MockAdapter((request) async {
      expect(request.uri.path, endsWith(Endpoints.refresh));
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      return response(200, {
        'success': true,
        'data': {
          'accessToken': 'fresh-access',
          'refreshToken': 'fresh-refresh',
          'accessTokenExpiresAt': '2030-01-01T00:00:00Z',
          'sessionId': 's1',
        },
      });
    });
    final repository = AuthRepository(AuthApi(ApiAccess(publicDio)), store);
    protectedDio = DioClient.create();
    protectedDio.interceptors.add(
      AuthInterceptor(protectedDio, store, repository),
    );
    api = ApiAccess(protectedDio);
  });

  tearDown(() {
    publicDio.close(force: true);
    protectedDio.close(force: true);
  });

  test('concurrent expired requests rotate token exactly once', () async {
    protectedDio.httpClientAdapter = MockAdapter((request) async {
      if (request.headers['Authorization'] == 'Bearer old-access') {
        return error(401, 'TOKEN_EXPIRED');
      }
      expect(request.headers['Authorization'], 'Bearer fresh-access');
      return response(200, {'success': true, 'data': 'ok'});
    });
    Future<String> fetch() => api.request(
      method: 'GET',
      path: Endpoints.me,
      decode: (value) => value as String,
    );
    expect(await Future.wait([fetch(), fetch()]), ['ok', 'ok']);
    expect(refreshCalls, 1);
    expect(store.current?.refreshToken, 'fresh-refresh');
  });

  test('forbidden does not refresh or clear session', () async {
    protectedDio.httpClientAdapter = MockAdapter(
      (_) async => error(403, 'FORBIDDEN'),
    );
    await expectLater(
      api.request(method: 'GET', path: Endpoints.me, decode: (v) => v),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'FORBIDDEN')),
    );
    expect(refreshCalls, 0);
    expect(store.current, isNotNull);
  });

  test('revoked session clears credentials', () async {
    protectedDio.httpClientAdapter = MockAdapter(
      (_) async => error(401, 'SESSION_REVOKED'),
    );
    await expectLater(
      api.request(method: 'GET', path: Endpoints.me, decode: (v) => v),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'SESSION_REVOKED'),
      ),
    );
    expect(store.current, isNull);
    expect(refreshCalls, 0);
  });

  test('protected client rejects an external origin', () async {
    protectedDio.httpClientAdapter = MockAdapter((_) async {
      fail('External request must not reach transport');
    });
    await expectLater(
      api.request(
        method: 'GET',
        path: 'https://example.test/path',
        decode: (v) => v,
      ),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'UNTRUSTED_ORIGIN'),
      ),
    );
  });
}
