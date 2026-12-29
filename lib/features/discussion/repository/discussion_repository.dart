import '../../../networks/api_access.dart';
import '../../../networks/endpoints.dart';
import '../model/course_message.dart';

class DiscussionRepository {
  DiscussionRepository(this._api);
  final ApiAccess _api;

  Future<MessagePage> history(
    String courseId, {
    int? before,
    int? after,
  }) => _api.request(
    method: 'GET',
    path: Endpoints.messages(courseId),
    query: {
      'limit': 20,
      if (before != null) 'before': before,
      if (after != null) 'after': after,
    },
    decode: (_) => throw const FormatException('Missing cursor metadata'),
    decodeWithMeta: (data, meta) {
      final messages = (data as List)
          .map(
            (item) =>
                CourseMessage.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);
      if (messages.any((message) => message.courseId != courseId)) {
        throw const FormatException('Unexpected course');
      }
      final page = meta as Map;
      return MessagePage(
        messages,
        page['nextCursor'] as int?,
        page['hasMore'] as bool,
      );
    },
  );

  Future<CourseMessage> send(String courseId, String body, String clientId) =>
      _api.request(
        method: 'POST',
        path: Endpoints.messages(courseId),
        body: {'body': body, 'clientId': clientId},
        decode: (data) {
          final message = CourseMessage.fromJson(
            Map<String, dynamic>.from(data as Map),
          );
          if (message.courseId != courseId ||
              (message.clientId != null && message.clientId != clientId)) {
            throw const FormatException('Unexpected message');
          }
          return message;
        },
      );

  Future<void> delete(String id) => _api.request<void>(
    method: 'DELETE',
    path: Endpoints.message(id),
    decode: (_) {},
  );
}
