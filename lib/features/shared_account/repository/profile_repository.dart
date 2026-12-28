import '../../../networks/api_access.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../auth/data/session_store.dart';
import '../../auth/model/auth_session.dart';

class ProfileRepository {
  ProfileRepository(this._api, this._store);
  final ApiAccess _api;
  final SessionStore _store;

  Future<void> updateName(String name, String userId) async {
    final session = _store.current;
    if (session == null || session.user.id != userId) {
      throw const ApiException(
        code: 'SESSION_CHANGED',
        message: 'Please sign in again.',
      );
    }
    final user = await _api.request<AuthUser>(
      method: 'PATCH',
      path: Endpoints.me,
      body: {'name': name.trim()},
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
}
