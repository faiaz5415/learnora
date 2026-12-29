import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/student/bloc/activity_list_cubit.dart';
import 'package:learnora/features/student/model/activity_page.dart';
import 'package:learnora/features/student/repository/student_activity_repository.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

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

Map<String, Object?> note() => {
  'id': 'note1',
  'lessonId': 'lesson1',
  'body': 'Remember this',
  'atSeconds': 25,
  'rev': 2,
  'updatedAt': '2026-01-01T00:00:00Z',
};
Map<String, Object?> review() => {
  'id': 'review1',
  'courseId': 'course1',
  'userId': 'student1',
  'userName': 'Student',
  'rating': 4,
  'comment': 'Helpful',
};
Map<String, Object?> course() => {
  'id': 'course1',
  'title': 'Course',
  'category': 'Technology',
  'level': 'beginner',
  'description': '',
  'status': 'published',
  'lessonCount': 3,
  'studentCount': 2,
  'price': 0,
  'ratingAverage': 4,
  'ratingCount': 1,
  'isEnrolled': true,
  'isBookmarked': true,
};
Map<String, Object?> ok(Object? data, {bool paged = false}) => {
  'success': true,
  'data': data,
  if (paged) 'meta': {'page': 1, 'hasNext': true},
};

void main() {
  late Dio dio;
  late _Adapter adapter;
  late StudentActivityRepository repo;
  setUp(() {
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repo = StudentActivityRepository(ApiAccess(dio));
  });
  tearDown(() => dio.close(force: true));

  test('wishlist loads courses and confirms save/remove', () async {
    adapter.body = ok([course()], paged: true);
    final result = await repo.bookmarks(1);
    expect(result.items.single.isBookmarked, true);
    expect(result.hasNext, true);
    expect(adapter.request.path, '/me/bookmarks');
    adapter.body = ok({'courseId': 'course1'});
    await repo.bookmark('course1', true);
    expect(adapter.request.method, 'PUT');
    expect(adapter.request.path, '/courses/course1/bookmark');
    adapter.status = 204;
    await repo.bookmark('course1', false);
    expect(adapter.request.method, 'DELETE');
  });

  test('notes list, detail, create, revision update and delete', () async {
    adapter.body = ok([note()], paged: true);
    final result = await repo.notes(
      1,
      lessonId: 'lesson1',
      query: ' remember ',
    );
    expect(result.items.single.timestamp, '0:25');
    expect(adapter.request.queryParameters, {
      'page': 1,
      'limit': 20,
      'lessonId': 'lesson1',
      'q': 'remember',
    });
    adapter.body = ok(note());
    final detail = await repo.note('note1');
    expect(adapter.request.path, '/notes/note1');
    adapter.status = 201;
    await repo.createNote(
      id: 'note1',
      lessonId: 'lesson1',
      body: 'Remember this',
      atSeconds: 25,
    );
    expect(adapter.request.method, 'POST');
    expect(adapter.request.data, {
      'id': 'note1',
      'lessonId': 'lesson1',
      'body': 'Remember this',
      'atSeconds': 25,
    });
    adapter.status = 200;
    await repo.updateNote(detail, 'Edited');
    expect(adapter.request.method, 'PATCH');
    expect(adapter.request.data, {'body': 'Edited', 'rev': 2});
    adapter.status = 204;
    await repo.deleteNote('note1');
    expect(adapter.request.method, 'DELETE');
    expect(adapter.request.path, '/notes/note1');
  });

  test('review uses server ownership and correct endpoints', () async {
    adapter.body = ok([review()], paged: true);
    expect((await repo.reviews('course1', 1)).items.single.userId, 'student1');
    expect(adapter.request.path, '/courses/course1/reviews');
    adapter.body = ok(review());
    await repo.review('course1', 4, 'Helpful');
    expect(adapter.request.method, 'PUT');
    expect(adapter.request.path, '/courses/course1/review');
    expect(adapter.request.data, {'rating': 4, 'comment': 'Helpful'});
    adapter.status = 204;
    await repo.deleteReview('review1');
    expect(adapter.request.path, '/reviews/review1');
    expect(adapter.request.method, 'DELETE');
  });

  test('failed saves preserve server conflict details', () async {
    adapter.status = 409;
    adapter.body = {
      'success': false,
      'error': {
        'code': 'REVISION_CONFLICT',
        'message': 'Note changed on another device',
      },
    };
    await expectLater(
      repo.updateNote(RemoteNote.fromJson(note()), 'new text'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'REVISION_CONFLICT',
        ),
      ),
    );
  });

  test(
    'list retains previous items when next page or deletion fails',
    () async {
      final cubit = ActivityListCubit<int>((page) async {
        if (page == 2) {
          throw const ApiException(
            code: 'NETWORK_ERROR',
            message: 'No connection',
          );
        }
        return const ActivityPage([1], 1, true);
      });
      await cubit.load();
      await cubit.load(more: true);
      expect(cubit.state.items, [1]);
      expect(cubit.state.error, 'No connection');
      await cubit.remove(
        () async =>
            throw const ApiException(code: 'FORBIDDEN', message: 'Forbidden'),
        (item) => item == 1,
        'Removed',
      );
      expect(cubit.state.items, [1]);
      expect(cubit.state.error, 'Forbidden');
      await cubit.close();
    },
  );
}
