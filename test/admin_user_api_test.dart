import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/admin/repository/admin_user_repository.dart';
import 'package:learnora/features/student/repository/course_repository.dart';
import 'package:learnora/features/shared_account/repository/notification_repository.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final responses = <ResponseBody>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return responses.removeAt(0);
  }

  void ok(Object? data, {int status = 200, bool paged = false}) {
    responses.add(
      ResponseBody.fromString(
        status == 204
            ? ''
            : jsonEncode({
                'success': true,
                'data': data,
                if (paged) 'meta': {'page': 1, 'hasNext': false},
              }),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  }

  void fail(String code, String message, int status) {
    responses.add(
      ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'error': {'code': code, 'message': message},
        }),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  }

  @override
  void close({bool force = false}) {}
}

const admin = AuthUser(
  id: 'admin',
  name: 'Admin',
  email: 'admin@example.test',
  role: AppRole.admin,
  isActive: true,
);
const target = AuthUser(
  id: 'user',
  name: 'User',
  email: 'user@example.test',
  role: AppRole.student,
  isActive: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Adapter adapter;
  late AdminUserRepository repository;
  late ApiAccess api;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    final sessions = SessionStore(const FlutterSecureStorage());
    await sessions.save(
      AuthSession(
        user: admin,
        accessToken: 'test',
        refreshToken: 'test',
        sessionId: 's1',
        accessTokenExpiresAt: DateTime.utc(2030),
      ),
    );
    adapter = _Adapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    api = ApiAccess(dio);
    repository = AdminUserRepository(api, sessions);
  });

  test('admin directory queries and CRUD follow documented contract', () async {
    adapter.ok([target.toJson()], paged: true);
    final page = await repository.list(admin, 2, 'User', 'student');
    expect(page.items.single.id, target.id);
    expect(adapter.requests.last.queryParameters, {
      'page': 2,
      'limit': 20,
      'q': 'User',
      'role': 'student',
    });
    adapter.ok(target.toJson());
    expect((await repository.detail(admin, 'user')).email, target.email);
    adapter.ok(target.toJson(), status: 201);
    await repository.create(
      admin,
      name: 'User',
      email: target.email,
      password: 'test-pass',
      role: AppRole.student,
    );
    expect(adapter.requests.last.data, {
      'name': 'User',
      'email': target.email,
      'password': 'test-pass',
      'role': 'student',
    });
    adapter.ok({...target.toJson(), 'role': 'instructor', 'isActive': false});
    final updated = await repository.update(
      admin,
      target,
      role: AppRole.instructor,
      active: false,
    );
    expect(updated.isActive, isFalse);
    expect(adapter.requests.last.data, {
      'role': 'instructor',
      'isActive': false,
    });
    adapter.ok(null, status: 204);
    await repository.delete(admin, target);
    expect(adapter.requests.last.method, 'DELETE');
    expect(adapter.requests.last.path, '/users/user');
  });

  test('self mutation is blocked and duplicate email is preserved', () async {
    await expectLater(
      repository.delete(admin, admin),
      throwsA(isA<ApiException>()),
    );
    expect(adapter.requests, isEmpty);
    adapter.fail('EMAIL_TAKEN', 'Email already used', 409);
    await expectLater(
      repository.create(
        admin,
        name: 'User',
        email: target.email,
        password: 'test-pass',
        role: AppRole.student,
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'EMAIL_TAKEN',
        ),
      ),
    );
  });

  test(
    'sync pull uses cursor only when present and handles invalid cursor',
    () async {
      final courses = CourseRepository(api);
      adapter.ok({'changes': [], 'cursor': 'next', 'hasMore': true});
      final result = await courses.pullChanges('s1');
      expect(result.hasMore, isTrue);
      expect(
        adapter.requests.last.queryParameters.containsKey('cursor'),
        isFalse,
      );
      adapter.fail('INVALID_CURSOR', 'Invalid cursor', 400);
      await expectLater(
        courses.pullChanges('s1', cursor: result.cursor),
        throwsA(
          isA<ApiException>().having(
            (error) => error.code,
            'code',
            'INVALID_CURSOR',
          ),
        ),
      );
      expect(adapter.requests.last.queryParameters['cursor'], 'next');
    },
  );
  test(
    'FCM registration transport uses documented payload and HTTP 204',
    () async {
      adapter.ok(null, status: 204);
      await NotificationRepository(api).registerDevice(
        sessionId: 's1',
        token: 'mock-fcm-test-only',
        platform: 'android',
      );
      expect(adapter.requests.last.method, 'PUT');
      expect(adapter.requests.last.path, '/me/device');
      expect(adapter.requests.last.data, {
        'token': 'mock-fcm-test-only',
        'platform': 'android',
      });
    },
  );
  test(
    'FCM registration preserves failures and rejects unexpected success',
    () async {
      final repository = NotificationRepository(api);
      Future<void> register() => repository.registerDevice(
        sessionId: 's1',
        token: 'mock-fcm-test-only',
        platform: 'android',
      );

      for (final (status, code) in [
        (401, 'TOKEN_MISSING'),
        (422, 'VALIDATION_ERROR'),
        (429, 'RATE_LIMITED'),
        (503, 'FEATURE_NOT_CONFIGURED'),
      ]) {
        adapter.fail(code, 'Fixture response', status);
        await expectLater(
          register(),
          throwsA(
            isA<ApiException>()
                .having((error) => error.statusCode, 'status', status)
                .having((error) => error.code, 'code', code),
          ),
        );
      }
      adapter.ok(null);
      await expectLater(
        register(),
        throwsA(
          isA<ApiException>().having(
            (error) => error.code,
            'code',
            'INVALID_RESPONSE',
          ),
        ),
      );
    },
  );
}
