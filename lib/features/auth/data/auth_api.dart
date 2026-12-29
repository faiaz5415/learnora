import 'package:dio/dio.dart';
import '../../../networks/api_access.dart';
import '../../../networks/endpoints.dart';
import '../model/auth_session.dart';

class AuthApi {
  AuthApi(this._api);
  final ApiAccess _api;

  Future<AuthSession> login({
    required String email,
    required String password,
    required String deviceName,
  }) => _api.request(
    method: 'POST',
    path: Endpoints.login,
    body: {
      'email': email.trim(),
      'password': password,
      'deviceName': deviceName,
    },
    decode: (data) =>
        AuthSession.fromJson(Map<String, dynamic>.from(data as Map)),
  );

  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required String deviceName,
  }) => _api.request(
    method: 'POST',
    path: Endpoints.register,
    body: {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'deviceName': deviceName,
    },
    decode: (data) =>
        AuthSession.fromJson(Map<String, dynamic>.from(data as Map)),
  );

  Future<void> requestResetCode(String email) => _api.request<void>(
    method: 'POST',
    path: Endpoints.forgotPassword,
    body: {'email': email.trim()},
    decode: (_) {},
  );

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _api.request<void>(
    method: 'POST',
    path: Endpoints.resetPassword,
    body: {'email': email.trim(), 'code': code, 'newPassword': newPassword},
    decode: (_) {},
  );

  Future<AuthSession> refresh(AuthSession session) => _api.request(
    method: 'POST',
    path: Endpoints.refresh,
    body: {'refreshToken': session.refreshToken},
    decode: (data) =>
        session.withTokenPair(Map<String, dynamic>.from(data as Map)),
  );

  Future<AuthUser> profile(String accessToken) => _api.request(
    method: 'GET',
    path: Endpoints.me,
    options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    decode: (data) => AuthUser.fromJson(Map<String, dynamic>.from(data as Map)),
  );

  Future<void> logout(String accessToken) => _api.request<void>(
    method: 'POST',
    path: Endpoints.logout,
    options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    decode: (_) {},
  );
}
