import 'package:dio/dio.dart';

import '../../../networks/api_access.dart';
import '../../../networks/dio/auth_interceptor.dart';
import '../../../networks/endpoints.dart';
import '../model/app_notification.dart';

class NotificationRepository {
  NotificationRepository(this._api);
  final ApiAccess _api;
  Future<NotificationPage> list({int page = 1, bool unreadOnly = false}) =>
      _api.request(
        method: 'GET',
        path: Endpoints.notifications,
        query: {'page': page, 'limit': 20, if (unreadOnly) 'unread': true},
        decode: (_) =>
            throw const FormatException('Missing notification pagination'),
        decodeWithMeta: (data, meta) => NotificationPage(
          (data as List)
              .map(
                (item) => AppNotification.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
          (meta as Map)['hasNext'] as bool,
        ),
      );

  /// Transport only. Call after real Firebase initialization and token refresh.
  /// Never use a fabricated token; server FCM keys must match the Firebase app.
  Future<void> registerDevice({
    required String sessionId,
    required String token,
    required String platform,
  }) => _api.request<void>(
    method: 'PUT',
    path: Endpoints.device,
    options: Options(extra: {AuthInterceptor.sessionKey: sessionId}),
    body: {'token': token, 'platform': platform},
    decode: (_) {},
  );
  Future<int> unreadCount() => _api.request(
    method: 'GET',
    path: Endpoints.unreadCount,
    decode: (data) => (data as Map)['count'] as int,
  );
  Future<void> markRead(String id) => _api.request<void>(
    method: 'POST',
    path: Endpoints.readNotification(id),
    decode: (_) {},
  );
  Future<void> markAllRead() => _api.request<void>(
    method: 'POST',
    path: Endpoints.readAllNotifications,
    decode: (_) {},
  );
}
