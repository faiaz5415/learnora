import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/bloc/account_action_cubit.dart';
import 'package:learnora/features/auth/data/auth_api.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/auth/repository/auth_repository.dart';
import 'package:learnora/features/shared_account/repository/profile_repository.dart';
import 'package:learnora/features/shared_account/repository/session_management_repository.dart';
import 'package:learnora/features/shared_account/bloc/sessions_cubit.dart';
import 'package:learnora/features/shared_account/model/account_session.dart';
import 'package:learnora/networks/exception_handler/api_feedback.dart';
import 'package:learnora/helpers/device_name_service.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _Adapter implements HttpClientAdapter {
  late RequestOptions request;
  Object? body;
  int status = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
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
  TestWidgetsFlutterBinding.ensureInitialized();
  late Dio dio;
  late _Adapter adapter;
  late SessionStore store;
  late AuthRepository auth;
  const student = AuthUser(
    id: 'test-user',
    name: 'Test Student',
    email: 'test@example.test',
    role: AppRole.student,
    isActive: true,
  );
  final session = AuthSession(
    user: student,
    accessToken: 'fixture-token',
    refreshToken: 'fixture-refresh',
    accessTokenExpiresAt: DateTime.utc(2100),
    sessionId: 'fixture-session',
  );

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DeviceNameService.channel, (call) async {
          expect(call.method, 'getDeviceModel');
          return {'manufacturer': 'Google', 'model': 'Pixel 9'};
        });
    FlutterSecureStorage.setMockInitialValues({});
    store = SessionStore(const FlutterSecureStorage());
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    auth = AuthRepository(AuthApi(ApiAccess(dio)), store);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DeviceNameService.channel, null);
    dio.close(force: true);
  });

  test('login sends the detected device name', () async {
    adapter.body = {'success': true, 'data': session.toJson()};
    await auth.login(student.email, 'fixture-password');
    expect(adapter.request.path, '/auth/login');
    expect(adapter.request.data, {
      'email': student.email,
      'password': 'fixture-password',
      'deviceName': 'Google Pixel 9',
    });
  });

  test(
    'registration sends no role and stores confirmed student session',
    () async {
      adapter.body = {'success': true, 'data': session.toJson()};
      final result = await auth.register(
        ' Test Student ',
        student.email,
        'fixture-password',
      );
      expect(adapter.request.path, '/auth/register');
      expect(adapter.request.data, {
        'name': 'Test Student',
        'email': student.email,
        'password': 'fixture-password',
        'deviceName': 'Google Pixel 9',
      });
      expect(result.user.role, AppRole.student);
      expect(store.current?.sessionId, session.sessionId);
    },
  );

  test('password recovery propagates unavailable service', () async {
    adapter.status = 503;
    adapter.body = {
      'success': false,
      'error': {'code': 'FEATURE_NOT_CONFIGURED', 'message': 'Unavailable'},
    };
    await expectLater(
      auth.requestResetCode(student.email),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'FEATURE_NOT_CONFIGURED',
        ),
      ),
    );
    expect(adapter.request.data, {'email': student.email});
  });

  test('password reset uses documented fields', () async {
    adapter.body = {'success': true, 'data': null};
    await auth.resetPassword(student.email, '123456', 'fixture-password');
    expect(adapter.request.path, '/auth/reset-password');
    expect(adapter.request.data, {
      'email': student.email,
      'code': '123456',
      'newPassword': 'fixture-password',
    });
  });

  test(
    'profile save preserves token pair and updates stored identity',
    () async {
      await store.save(session);
      adapter.body = {
        'success': true,
        'data': {...student.toJson(), 'name': 'Updated Student'},
      };
      await ProfileRepository(
        ApiAccess(dio),
        store,
      ).updateName('Updated Student', student.id);
      expect(adapter.request.method, 'PATCH');
      expect(adapter.request.data, {'name': 'Updated Student'});
      expect(store.current?.user.name, 'Updated Student');
      expect(store.current?.accessToken, session.accessToken);
      expect((await store.restore())?.user.name, 'Updated Student');
    },
  );

  test('account action prevents duplicate submissions', () async {
    final cubit = AccountActionCubit();
    addTearDown(cubit.close);
    var count = 0;
    final first = cubit.execute(() async {
      count++;
    });
    await cubit.execute(() async {
      count++;
    });
    await first;
    expect(count, 1);
    expect(cubit.state.status, AccountActionStatus.success);
  });

  test('profile refresh reads GET /me and updates the cached user', () async {
    await store.save(session);
    adapter.body = {
      'success': true,
      'data': {...student.toJson(), 'name': 'Server name'},
    };
    await ProfileRepository(ApiAccess(dio), store).refreshProfile(student.id);
    expect(adapter.request.method, 'GET');
    expect(adapter.request.path, '/me');
    expect(store.current?.user.name, 'Server name');
    expect(store.current?.refreshToken, session.refreshToken);
  });

  test(
    'change password sends exact fields and preserves current session',
    () async {
      await store.save(session);
      adapter.status = 204;
      await ProfileRepository(
        ApiAccess(dio),
        store,
      ).changePassword(student.id, 'old-fixture', 'new-fixture');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.path, '/me/password');
      expect(adapter.request.data, {
        'currentPassword': 'old-fixture',
        'newPassword': 'new-fixture',
      });
      expect(store.current?.sessionId, session.sessionId);
    },
  );

  test('change password preserves server validation feedback', () async {
    await store.save(session);
    adapter.status = 422;
    adapter.body = {
      'success': false,
      'error': {
        'code': 'VALIDATION_ERROR',
        'message': 'Current password is incorrect',
      },
    };
    await expectLater(
      ProfileRepository(
        ApiAccess(dio),
        store,
      ).changePassword(student.id, 'wrong', 'new-fixture'),
      throwsA(
        isA<ApiException>().having(
          ApiFeedback.message,
          'feedback',
          'Current password is incorrect',
        ),
      ),
    );
    expect(store.current?.sessionId, session.sessionId);
  });

  AccountSession device({bool current = false}) => AccountSession(
    id: current ? session.sessionId : 'other-session',
    deviceName: 'Test device',
    createdAt: DateTime.utc(2026),
    lastUsedAt: DateTime.utc(2026),
    expiresAt: DateTime.utc(2100),
    isCurrent: current,
  );

  test('sessions list decodes the documented device schema', () async {
    await store.save(session);
    adapter.body = {
      'success': true,
      'data': [
        {
          'id': session.sessionId,
          'deviceName': 'Test device',
          'createdAt': '2026-01-01T00:00:00Z',
          'lastUsedAt': '2026-01-02T00:00:00Z',
          'expiresAt': '2100-01-01T00:00:00Z',
          'isCurrent': true,
        },
      ],
    };
    final repository = SessionManagementRepository(ApiAccess(dio), store);
    final cubit = SessionsCubit(repository, student.id);
    addTearDown(cubit.close);
    await cubit.load();
    expect(adapter.request.method, 'GET');
    expect(adapter.request.path, '/auth/sessions');
    expect(cubit.state.devices?.single.isCurrent, isTrue);
    expect(cubit.state.devices?.single.deviceName, 'Test device');
    adapter.status = 500;
    adapter.body = {
      'success': false,
      'error': {'code': 'INTERNAL_ERROR', 'message': 'Failed'},
    };
    await cubit.load();
    expect(cubit.state.devices?.length, 1);
    expect(cubit.state.error?.code, 'INTERNAL_ERROR');
  });

  test('revoking another device preserves the local session', () async {
    await store.save(session);
    adapter.status = 204;
    await SessionManagementRepository(
      ApiAccess(dio),
      store,
    ).revoke(student.id, device());
    expect(adapter.request.method, 'DELETE');
    expect(adapter.request.path, '/auth/sessions/other-session');
    expect(store.current?.sessionId, session.sessionId);
  });

  test(
    'revoking the current device clears the session and reports intentional sign-out',
    () async {
      await store.save(session);
      adapter.status = 204;
      final invalidated = store.invalidations.first;
      await SessionManagementRepository(
        ApiAccess(dio),
        store,
      ).revoke(student.id, device(current: true));
      expect((await invalidated).signedOut, isTrue);
      expect(store.current, isNull);
      expect(await store.restore(), isNull);
    },
  );

  test(
    'logout all clears session only after successful server response',
    () async {
      await store.save(session);
      final repository = SessionManagementRepository(ApiAccess(dio), store);
      adapter.status = 500;
      adapter.body = {
        'success': false,
        'error': {'code': 'INTERNAL_ERROR', 'message': 'Failed'},
      };
      await expectLater(
        repository.logoutAll(student.id),
        throwsA(isA<ApiException>()),
      );
      expect(store.current?.sessionId, session.sessionId);
      adapter.status = 204;
      final invalidated = store.invalidations.first;
      await repository.logoutAll(student.id);
      expect(adapter.request.method, 'POST');
      expect(adapter.request.path, '/auth/logout-all');
      expect((await invalidated).signedOut, isTrue);
      expect(await store.restore(), isNull);
    },
  );

  test('token refresh preserves a newer saved profile', () async {
    await store.save(session);
    final updated = AuthUser.fromJson({
      ...student.toJson(),
      'name': 'New name',
    });
    await store.updateUserIfCurrent(session.sessionId, updated);
    final rotated = session.withTokenPair({
      'accessToken': 'new-token',
      'refreshToken': 'new-refresh',
      'accessTokenExpiresAt': DateTime.utc(2100).toIso8601String(),
      'sessionId': session.sessionId,
    });
    expect(
      await store.replaceIfCurrent(session, rotated, preserveUser: true),
      isTrue,
    );
    expect(store.current?.user.name, 'New name');
    expect(store.current?.accessToken, 'new-token');
  });
}
