import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/student/bloc/catalog_cubit.dart';
import 'package:learnora/features/student/repository/course_repository.dart';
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

Map<String, Object?> course(String id, {bool enrolled = false}) => {
  'id': id,
  'title': 'Course $id',
  'category': 'Technology',
  'level': 'beginner',
  'status': 'published',
  'description': 'Learning material',
  'thumbnailUrl': null,
  'instructorName': 'Teacher',
  'lessonCount': 10,
  'studentCount': 5,
  'price': 0,
  'ratingAverage': 4.5,
  'ratingCount': 2,
  'isEnrolled': enrolled,
};

Map<String, Object?> envelope(
  List<Object?> data, {
  int page = 1,
  bool hasNext = false,
}) => {
  'success': true,
  'data': data,
  'meta': {'page': page, 'total': 2, 'hasNext': hasNext},
};

void main() {
  late Dio dio;
  late _Adapter adapter;
  late CourseRepository repository;

  setUp(() {
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repository = CourseRepository(ApiAccess(dio));
  });
  tearDown(() => dio.close(force: true));

  test(
    'catalog preserves pagination metadata and sends server filters',
    () async {
      adapter.body = envelope([course('a')], page: 2);
      final result = await repository.catalog(
        page: 2,
        query: ' Flutter ',
        category: 'Technology',
        level: 'beginner',
        sort: 'rating',
      );
      expect(adapter.request.path, '/courses');
      expect(adapter.request.queryParameters, {
        'page': 2,
        'limit': 20,
        'q': 'Flutter',
        'status': 'published',
        'category': 'Technology',
        'level': 'beginner',
        'sort': 'rating',
      });
      expect(result.page, 2);
      expect(result.courses.single.title, 'Course a');
      expect(result.courses.single.hasProgress, isFalse);
    },
  );

  test('enrolled course percent is authoritative', () async {
    adapter.body = envelope([
      {
        'enrollment': {'id': 'e', 'courseId': 'a'},
        'course': course('a', enrolled: true),
        'percent': 37,
      },
    ]);
    final result = await repository.enrolled();
    expect(adapter.request.path, '/me/courses');
    expect(result.courses.single.percentage, 37);
    expect(result.courses.single.enrolled, isTrue);
  });

  test(
    'pagination deduplicates items and retains content on failure',
    () async {
      final cubit = CatalogCubit(repository);
      addTearDown(cubit.close);
      adapter.body = envelope([course('a')], hasNext: true);
      await cubit.refresh();
      adapter.body = envelope([course('a'), course('b')], page: 2);
      await cubit.loadMore();
      expect(cubit.state.courses.map((item) => item.id), ['a', 'b']);
      adapter.status = 503;
      adapter.body = {
        'success': false,
        'error': {'code': 'UNAVAILABLE', 'message': 'Temporarily unavailable'},
      };
      await cubit.refresh();
      expect(cubit.state.error?.statusCode, 503);
      expect(cubit.state.courses.length, 2);
    },
  );

  test('free enrollment confirms id and leave handles 204', () async {
    adapter.body = {
      'success': true,
      'data': {'id': 'e', 'courseId': 'a'},
    };
    await repository.enroll('a');
    expect(adapter.request.method, 'POST');
    expect(adapter.request.path, '/courses/a/enroll');
    adapter.status = 204;
    await repository.leave('a');
    expect(adapter.request.method, 'DELETE');
    expect(adapter.request.path, '/courses/a/enroll');
  });

  test('payment required response retains the server error', () async {
    adapter.status = 402;
    adapter.body = {
      'success': false,
      'error': {'code': 'PAYMENT_REQUIRED', 'message': 'Payment required'},
    };
    await expectLater(
      repository.enroll('a'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'PAYMENT_REQUIRED',
        ),
      ),
    );
  });

  test('course progress decodes saved lesson status and position', () async {
    adapter.body = {
      'success': true,
      'data': {
        'courseId': 'a',
        'totalLessons': 2,
        'completedLessons': 1,
        'percent': 50,
        'lessons': [
          {
            'lessonId': 'l1',
            'positionSeconds': 90,
            'status': 'completed',
            'updatedAt': '2026-12-29T00:00:00Z',
          },
          {
            'lessonId': 'l2',
            'positionSeconds': 12,
            'status': 'in_progress',
            'updatedAt': '2026-12-29T00:01:00Z',
          },
        ],
      },
    };
    final result = await repository.progress('a');
    expect(adapter.request.path, '/courses/a/progress');
    expect(result.percent, 50);
    expect(result.lessons['l1']?.completed, isTrue);
    expect(result.lessons['l2']?.positionSeconds, 12);
  });

  test('lesson progress sends documented PUT body', () async {
    adapter.body = {
      'success': true,
      'data': {
        'lessonId': 'l1',
        'positionSeconds': 12,
        'status': 'completed',
        'updatedAt': '2026-12-29T00:00:00Z',
      },
    };
    final result = await repository.saveProgress(
      'l1',
      positionSeconds: 12,
      completed: true,
    );
    expect(adapter.request.method, 'PUT');
    expect(adapter.request.path, '/lessons/l1/progress');
    expect(adapter.request.data, {'positionSeconds': 12, 'completed': true});
    expect(result.completed, isTrue);
  });

  test(
    'lesson playback keeps resume position and signed URL metadata',
    () async {
      adapter.body = {
        'success': true,
        'data': {
          'lessonId': 'l1',
          'kind': 'video',
          'mimeType': 'video/mp4',
          'url': 'https://example.test/stream?signature=fixture',
          'hlsUrl': null,
          'urlExpiresAt': '2026-12-29T00:20:00Z',
          'resumeAtSeconds': 12,
          'durationSeconds': 100,
        },
      };
      final result = await repository.playback('l1');
      expect(adapter.request.path, '/lessons/l1/playback');
      expect(result.resumeAtSeconds, 12);
      expect(result.durationSeconds, 100);
      expect(result.hlsUrl, isNull);
    },
  );

  test('article lesson loads real content', () async {
    adapter.body = {
      'success': true,
      'data': {
        'id': 'l1',
        'courseId': 'a',
        'title': 'Introduction',
        'type': 'article',
        'content': 'Lesson text',
        'mediaId': null,
        'durationSeconds': 0,
        'position': 1,
        'isLocked': false,
        'isPreview': false,
      },
    };
    final result = await repository.lesson('l1');
    expect(adapter.request.path, '/lessons/l1');
    expect(result.content, 'Lesson text');
    expect(result.isLocked, isFalse);
  });
}
