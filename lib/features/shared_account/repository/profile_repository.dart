import 'package:dio/dio.dart';

import '../../../networks/api_access.dart';
import '../../../networks/dio/auth_interceptor.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../auth/data/session_store.dart';
import '../../auth/model/auth_session.dart';

class ProfileRepository {
  ProfileRepository(this._api, this._store);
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

  Future<void> refreshProfile(String userId) => _loadProfile(userId, 'GET');

  Future<void> updateName(String name, String userId) =>
      _loadProfile(userId, 'PATCH', body: {'name': name.trim()});

  Future<void> _loadProfile(
    String userId,
    String method, {
    Object? body,
  }) async {
    final session = _session(userId);
    final user = await _api.request<AuthUser>(
      method: method,
      path: Endpoints.me,
      body: body,
      options: _options(session),
      decode: (data) =>
          AuthUser.fromJson(Map<String, dynamic>.from(data as Map)),
    );
    if (user.id != userId || !user.isActive || user.role != session.user.role) {
      await _store.invalidateIfCurrent(
        session.sessionId,
        'Account access changed. Please sign in again.',
      );
      throw const ApiException(
        code: 'SESSION_CHANGED',
        message: 'Account access changed. Please sign in again.',
      );
    }
    if (!await _store.updateUserIfCurrent(session.sessionId, user)) {
      throw const ApiException(
        code: 'SESSION_CHANGED',
        message: 'Please sign in again.',
      );
    }
  }

  Future<void> changePassword(
    String userId,
    String currentPassword,
    String newPassword,
  ) async {
    final session = _session(userId);
    try {
      await _api.request<void>(
        method: 'POST',
        path: Endpoints.changePassword,
        options: _options(session),
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
        decode: (_) {},
      );
    } on ApiException catch (error) {
      if (error.code != 'INVALID_CREDENTIALS') rethrow;
      throw ApiException(
        code: 'CURRENT_PASSWORD_INCORRECT',
        message: 'Current password is incorrect.',
        statusCode: error.statusCode,
        requestId: error.requestId,
      );
    }
    if (_store.current?.sessionId != session.sessionId) {
      throw const ApiException(
        code: 'SESSION_CHANGED',
        message: 'Please sign in again.',
      );
    }
  }
}
