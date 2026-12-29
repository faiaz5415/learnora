import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/bloc/auth_bloc.dart';
import 'package:learnora/features/auth/bloc/auth_event.dart';
import 'package:learnora/features/auth/bloc/auth_state.dart';
import 'package:learnora/features/auth/data/auth_api.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/auth/model/session_verification.dart';
import 'package:learnora/features/auth/repository/auth_repository.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _ProfileAdapter implements HttpClientAdapter {
  bool available = false;
  bool forbidden = false;
  late AuthUser user;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!available) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    final body = forbidden
        ? {
            'success': false,
            'error': {'code': 'FORBIDDEN', 'message': 'Access denied'},
          }
        : {'success': true, 'data': user.toJson()};
    return ResponseBody.fromString(
      jsonEncode(body),
      forbidden ? 403 : 200,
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
  late SessionStore store;
  late AuthRepository repository;
  late _ProfileAdapter adapter;
  late Dio dio;
  const student = AuthUser(
    id: 'student-test',
    name: 'Test Student',
    email: 's@example.test',
    role: AppRole.student,
    isActive: true,
  );
  const admin = AuthUser(
    id: 'admin-test',
    name: 'Test Admin',
    email: 'a@example.test',
    role: AppRole.admin,
    isActive: true,
  );
  Future<void> seed(AuthUser user) => store.save(
    AuthSession(
      user: user,
      accessToken: 'test-access',
      refreshToken: 'test-refresh',
      accessTokenExpiresAt: DateTime.utc(2100),
      sessionId: 'test-session',
    ),
  );

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    store = SessionStore(const FlutterSecureStorage());
    adapter = _ProfileAdapter()..user = student;
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repository = AuthRepository(AuthApi(ApiAccess(dio)), store);
  });
  tearDown(() => dio.close(force: true));

  test('cached student requires recheck before session is verified', () async {
    await seed(student);
    final offline = await repository.restoreWithVerification();
    expect(offline.session?.user.id, student.id);
    expect(offline.verification, SessionVerification.cachedUnverified);
    adapter.available = true;
    final online = await repository.restoreWithVerification();
    expect(online.verification, SessionVerification.verified);
    expect(online.session?.user.id, student.id);
  });

  test('management user cannot use cached offline access', () async {
    await seed(admin);
    await expectLater(
      repository.restoreWithVerification(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'NETWORK_ERROR',
        ),
      ),
    );
  });

  test('profile rejection clears the cached identity', () async {
    await seed(student);
    adapter.available = true;
    adapter.forbidden = true;
    final result = await repository.restoreWithVerification();
    expect(result.session, isNull);
    expect(store.current, isNull);
  });

  test(
    'manual student recheck does not leave authenticated workspace while checking',
    () async {
      await seed(student);
      final bloc = AuthBloc(repository);
      addTearDown(bloc.close);
      final restored = bloc.stream.firstWhere(
        (state) => state.status == AuthStatus.authenticated,
      );
      bloc.add(const AuthStarted());
      final cached = await restored;
      expect(cached.verification, SessionVerification.cachedUnverified);
      adapter.available = true;
      final checking = bloc.stream.firstWhere((state) => state.isRechecking);
      final verified = bloc.stream.firstWhere(
        (state) =>
            state.status == AuthStatus.authenticated &&
            state.verification == SessionVerification.verified,
      );
      bloc.add(const AuthRecheckRequested());
      expect((await checking).status, AuthStatus.authenticated);
      expect((await verified).user?.id, student.id);
    },
  );
}
