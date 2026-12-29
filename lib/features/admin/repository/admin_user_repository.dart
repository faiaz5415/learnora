import 'package:dio/dio.dart';

import '../../../networks/api_access.dart';
import '../../../networks/dio/auth_interceptor.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../auth/data/session_store.dart';
import '../../auth/model/auth_session.dart';
import '../../student/model/activity_page.dart';
import '../model/admin_models.dart';

class AdminUserRepository {
  AdminUserRepository(this._api, this._sessions);
  final ApiAccess _api;
  final SessionStore _sessions;

  Options _options(AuthUser actor, {AuthUser? target}) {
    final current = _sessions.current;
    if (current == null ||
        current.user.id != actor.id ||
        current.user.role != AppRole.admin ||
        !current.user.isActive ||
        (target != null &&
            !AdminActionPolicy.canManage(current.user, target))) {
      throw const ApiException(
        code: 'FORBIDDEN',
        message: 'This account action is not allowed.',
      );
    }
    return Options(extra: {AuthInterceptor.sessionKey: current.sessionId});
  }

  AuthUser _decode(Object? data, {String? id}) {
    final user = AuthUser.fromJson(Map<String, dynamic>.from(data as Map));
    if (id != null && user.id != id) {
      throw const FormatException('Unexpected user ID');
    }
    return user;
  }

  Future<ActivityPage<AuthUser>> list(
    AuthUser actor,
    int page,
    String query,
    String role,
  ) async => _api.request(
    method: 'GET',
    path: Endpoints.users,
    options: _options(actor),
    query: {
      'page': page,
      'limit': 20,
      if (query.isNotEmpty) 'q': query,
      if (role.isNotEmpty) 'role': role,
    },
    decode: (_) => throw const FormatException('Missing pagination'),
    decodeWithMeta: (data, meta) =>
        ActivityPage.fromJson(data, meta, AuthUser.fromJson),
  );

  Future<AuthUser> detail(AuthUser actor, String id) async => _api.request(
    method: 'GET',
    path: Endpoints.user(id),
    options: _options(actor),
    decode: (data) => _decode(data, id: id),
  );

  Future<AuthUser> create(
    AuthUser actor, {
    required String name,
    required String email,
    required String password,
    required AppRole role,
  }) async => _api.request(
    method: 'POST',
    path: Endpoints.users,
    options: _options(actor),
    body: {
      'name': name,
      'email': email,
      'password': password,
      'role': role.name,
    },
    decode: _decode,
  );

  Future<AuthUser> update(
    AuthUser actor,
    AuthUser target, {
    String? name,
    AppRole? role,
    bool? active,
  }) async => _api.request(
    method: 'PATCH',
    path: Endpoints.user(target.id),
    options: _options(actor, target: target),
    body: {
      if (name != null) 'name': name,
      if (role != null) 'role': role.name,
      if (active != null) 'isActive': active,
    },
    decode: (data) => _decode(data, id: target.id),
  );

  Future<void> delete(AuthUser actor, AuthUser target) async =>
      _api.request<void>(
        method: 'DELETE',
        path: Endpoints.user(target.id),
        options: _options(actor, target: target),
        decode: (_) {},
      );
}
