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
    FlutterSecureStorage.setMockInitialValues({});
    store = SessionStore(const FlutterSecureStorage());
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    auth = AuthRepository(AuthApi(ApiAccess(dio)), store);
  });
  tearDown(() => dio.close(force: true));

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
        'deviceName': 'Learnora mobile',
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
}
