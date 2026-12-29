import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/discussion/repository/discussion_repository.dart';
import 'package:learnora/features/shared_account/repository/notification_repository.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';
import 'package:learnora/networks/realtime/realtime_service.dart';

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
      status == 204 ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> message() => {
  'id': 'm1',
  'seq': 42,
  'courseId': 'c1',
  'userId': 'u1',
  'userName': 'Learner',
  'body': 'Question',
  'clientId': 'client-id',
  'createdAt': '2026-01-01T00:00:00Z',
};
Map<String, Object?> notification() => {
  'id': 'n1',
  'type': 'assignment.graded',
  'title': 'Graded',
  'body': 'Feedback available',
  'data': {},
  'createdAt': '2026-01-01T00:00:00Z',
  'readAt': null,
};
Map<String, Object?> ok(Object? data, {Object? meta}) => {
  'success': true,
  'data': data,
  if (meta != null) 'meta': meta,
};

void main() {
  late Dio dio;
  late _Adapter adapter;
  late DiscussionRepository discussion;
  late NotificationRepository notifications;
  setUp(() {
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    discussion = DiscussionRepository(ApiAccess(dio));
    notifications = NotificationRepository(ApiAccess(dio));
  });
  tearDown(() => dio.close(force: true));

  test('history reads cursor and uses before/after parameters', () async {
    adapter.body = ok([message()], meta: {'nextCursor': 42, 'hasMore': true});
    final page = await discussion.history('c1', before: 60);
    expect(page.messages.single.seq, 42);
    expect(page.hasMore, true);
    expect(page.nextCursor, 42);
    expect(adapter.request.path, '/courses/c1/messages');
    expect(adapter.request.queryParameters, {'limit': 20, 'before': 60});
    await discussion.history('c1', after: 38);
    expect(adapter.request.queryParameters, {'limit': 20, 'after': 38});
  });
  test('message send preserves client id and delete handles 204', () async {
    adapter.status = 201;
    adapter.body = ok(message());
    expect(
      (await discussion.send('c1', 'Question', 'client-id')).clientId,
      'client-id',
    );
    expect(adapter.request.method, 'POST');
    expect(adapter.request.data, {'body': 'Question', 'clientId': 'client-id'});
    adapter.status = 204;
    await discussion.delete('m1');
    expect(adapter.request.method, 'DELETE');
    expect(adapter.request.path, '/messages/m1');
  });
  test(
    'notifications paginate, parse unread, and acknowledge read endpoints',
    () async {
      adapter.body = ok([notification()], meta: {'page': 2, 'hasNext': true});
      final page = await notifications.list(page: 2, unreadOnly: true);
      expect(page.items.single.unread, true);
      expect(page.hasNext, true);
      expect(adapter.request.queryParameters, {
        'page': 2,
        'limit': 20,
        'unread': true,
      });
      adapter.body = ok({'count': 4});
      expect(await notifications.unreadCount(), 4);
      expect(adapter.request.path, '/notifications/unread-count');
      adapter.status = 204;
      await notifications.markRead('n1');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.path, '/notifications/n1/read');
      await notifications.markAllRead();
      expect(adapter.request.path, '/notifications/read-all');
    },
  );
  test('server enrollment restriction is preserved', () async {
    adapter.status = 403;
    adapter.body = {
      'success': false,
      'error': {'code': 'NOT_ENROLLED', 'message': 'Enroll first'},
    };
    await expectLater(
      discussion.history('c1'),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'NOT_ENROLLED'),
      ),
    );
  });
  test('invalid cursor response is not mistaken for an empty chat', () async {
    adapter.body = ok([message()]);
    await expectLater(
      discussion.history('c1'),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
      ),
    );
  });
  test('websocket event envelope preserves the course identifier', () {
    final event = RealtimeEvent.fromJson({
      'type': 'message.created',
      'data': message(),
    });
    expect(event.type, 'message.created');
    expect(event.data['courseId'], 'c1');
  });
}
