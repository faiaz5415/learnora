import '../../../helpers/device_name_service.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../data/auth_api.dart';
import '../data/session_store.dart';
import '../model/auth_session.dart';
import '../model/session_verification.dart';

class AuthRepository {
  AuthRepository(
    this._api,
    this._store, {
    DeviceNameService deviceNameService = const DeviceNameService(),
  }) : _deviceNameService = deviceNameService;
  final AuthApi _api;
  final SessionStore _store;
  final DeviceNameService _deviceNameService;
  Future<AuthSession>? _refreshInFlight;

  Stream<SessionInvalidation> get invalidations => _store.invalidations;
  AuthSession? get currentSession => _store.current;

  static const sessionInvalidCodes = {
    'TOKEN_MISSING',
    'TOKEN_INVALID',
    'SESSION_REVOKED',
    'REFRESH_TOKEN_INVALID',
    'REFRESH_TOKEN_REUSED',
    'ACCOUNT_DISABLED',
  };

  Future<AuthSession?> restore() async =>
      (await restoreWithVerification()).session;

  Future<AuthRestoreResult> restoreWithVerification() async {
    final cached = await _store.restore();
    if (cached == null) return const AuthRestoreResult(null);
    if (!cached.user.isActive) {
      await _store.clear();
      return const AuthRestoreResult(null);
    }
    try {
      var session = cached;
      if (!session.accessTokenExpiresAt.isAfter(DateTime.now().toUtc())) {
        session = await refresh();
      }
      AuthUser user;
      try {
        user = await _api.profile(session.accessToken);
      } on ApiException catch (error) {
        if (error.code != 'TOKEN_EXPIRED') rethrow;
        session = await refresh();
        user = await _api.profile(session.accessToken);
      }
      if (!user.isActive || user.id != session.user.id) {
        await _store.invalidateIfCurrent(
          session.sessionId,
          'Please sign in again.',
        );
        return const AuthRestoreResult(null);
      }
      final checked = session.withUser(user);
      if (!await _store.replaceIfCurrent(session, checked)) {
        return const AuthRestoreResult(null);
      }
      return AuthRestoreResult(checked);
    } on ApiException catch (error) {
      if (sessionInvalidCodes.contains(error.code) ||
          error.statusCode == 401 ||
          error.statusCode == 403) {
        await _store.invalidateIfCurrent(cached.sessionId, error.message);
        return const AuthRestoreResult(null);
      }
      // Offline student access is limited to previously authorized local
      // content. Admin and instructor must verify their role online.
      if ({'NETWORK_ERROR', 'TIMEOUT'}.contains(error.code) &&
          cached.user.role == AppRole.student) {
        return AuthRestoreResult(
          _store.current,
          verification: SessionVerification.cachedUnverified,
        );
      }
      rethrow;
    }
  }

  Future<AuthSession> login(String email, String password) async {
    final session = await _api.login(
      email: email,
      password: password,
      deviceName: await _deviceNameService.getName(),
    );
    if (!session.user.isActive) {
      throw const ApiException(
        code: 'ACCOUNT_DISABLED',
        message: 'This account is disabled.',
      );
    }
    await _store.save(session);
    return session;
  }

  Future<AuthSession> register(
    String name,
    String email,
    String password,
  ) async {
    final session = await _api.register(
      name: name,
      email: email,
      password: password,
      deviceName: await _deviceNameService.getName(),
    );
    if (!session.user.isActive || session.user.role != AppRole.student) {
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Unable to confirm the new student account. Please sign in.',
      );
    }
    await _store.save(session);
    return session;
  }

  Future<void> requestResetCode(String email) => _api.requestResetCode(email);

  Future<void> resetPassword(String email, String code, String password) =>
      _api.resetPassword(email: email, code: code, newPassword: password);

  /// Single-flight: server rotates refresh tokens and forbids token reuse.
  Future<AuthSession> refresh() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final session = _store.current;
    if (session == null) {
      return Future.error(
        const ApiException(
          code: 'TOKEN_MISSING',
          message: 'Please sign in again.',
        ),
      );
    }
    final future = _refresh(
      session,
    ).whenComplete(() => _refreshInFlight = null);
    _refreshInFlight = future;
    return future;
  }

  Future<AuthSession> _refresh(AuthSession old) async {
    try {
      final next = await _api.refresh(old);
      if (!await _store.replaceIfCurrent(old, next, preserveUser: true)) {
        throw const ApiException(
          code: 'SESSION_CHANGED',
          message: 'Please sign in again.',
        );
      }
      final current = _store.current;
      if (current == null || current.sessionId != old.sessionId) {
        throw const ApiException(
          code: 'SESSION_CHANGED',
          message: 'Please sign in again.',
        );
      }
      return current;
    } on ApiException catch (error) {
      if (sessionInvalidCodes.contains(error.code)) {
        await _store.invalidateIfCurrent(old.sessionId, error.message);
      }
      rethrow;
    }
  }

  Future<void> logout() async {
    final pending = _refreshInFlight;
    if (pending != null) {
      try {
        await pending;
      } on Object {
        /* Continue local logout. */
      }
    }
    try {
      var session = _store.current;
      if (session == null) return;
      if (!session.accessTokenExpiresAt.isAfter(DateTime.now().toUtc())) {
        session = await refresh();
      }
      try {
        await _api.logout(session.accessToken);
      } on ApiException catch (error) {
        if (error.code != 'TOKEN_EXPIRED') rethrow;
        // The server rejected the token before processing logout; refresh once.
        final renewed = await refresh();
        await _api.logout(renewed.accessToken);
      }
    } on ApiException catch (error) {
      if (error.code != 'SESSION_REVOKED') rethrow;
    } finally {
      // Local sign-out must work even if the server cannot be reached.
      await _store.clear();
    }
  }
}
