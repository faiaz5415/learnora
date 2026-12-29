import 'package:dio/dio.dart';

import '../../../networks/api_access.dart';
import '../../../networks/dio/auth_interceptor.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../auth/data/session_store.dart';
import '../../auth/model/auth_session.dart';
import '../model/account_session.dart';

class SessionManagementRepository {
  SessionManagementRepository(this._api, this._store);
  final ApiAccess _api;
  final SessionStore _store;

  AuthSession _session(String userId) {
    final session = _store.current;
    if (session == null || session.user.id != userId) {
      throw const ApiException(
        code: 'SESSION_CHANGED',
        message: 'Please sign in again.',
      );
    }
    return session;
  }

  Options _options(AuthSession session) =>
      Options(extra: {AuthInterceptor.sessionKey: session.sessionId});

  void _verify(AuthSession session) {
    if (_store.current?.sessionId != session.sessionId) {
      throw const ApiException(
        code: 'SESSION_CHANGED',
        message: 'Please sign in again.',
      );
    }
  }

  Future<List<AccountSession>> list(String userId) async {
    final session = _session(userId);
    final devices = await _api.request<List<AccountSession>>(
      method: 'GET',
      path: Endpoints.sessions,
      options: _options(session),
      decode: (data) => (data as List)
          .map(
            (item) =>
                AccountSession.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
    );
    _verify(session);
    return devices;
  }

  Future<void> revoke(String userId, AccountSession device) async {
    final session = _session(userId);
    await _api.request<void>(
      method: 'DELETE',
      path: Endpoints.session(device.id),
      options: _options(session),
      decode: (_) {},
    );
    if (device.id == session.sessionId || device.isCurrent) {
      await _store.invalidateIfCurrent(
        session.sessionId,
        'Signed out successfully.',
        signedOut: true,
      );
    } else {
      _verify(session);
    }
  }

  Future<void> logoutAll(String userId) async {
    final session = _session(userId);
    await _api.request<void>(
      method: 'POST',
      path: Endpoints.logoutAll,
      options: _options(session),
      decode: (_) {},
    );
    await _store.invalidateIfCurrent(
      session.sessionId,
      'Signed out of all devices.',
      signedOut: true,
    );
  }
}
