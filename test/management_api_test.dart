import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/management/bloc/management_cubits.dart';
import 'package:learnora/features/management/model/remote_management.dart';
import 'package:learnora/features/management/repository/management_repository.dart';
import 'package:learnora/features/student/model/activity_page.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/dio/api_log_interceptor.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final responses = <ResponseBody>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return responses.removeAt(0);
  }

  void ok(Object? data, {int status = 200, bool paged = false}) {
    responses.add(
      ResponseBody.fromString(
        status == 204
            ? ''
            : jsonEncode({
                'success': true,
                'data': data,
                if (paged) 'meta': {'page': 1, 'hasNext': false},
              }),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  }

  void fail(String code, String message, int status) {
    responses.add(
      ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'error': {'code': code, 'message': message},
        }),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  }

  @override
  void close({bool force = false}) {}
}

const instructor = AuthUser(
  id: 'teacher1',
  name: 'Instructor',
  email: 'teacher@example.test',
  role: AppRole.instructor,
  isActive: true,
);
const admin = AuthUser(
  id: 'admin1',
  name: 'Admin',
  email: 'admin@example.test',
  role: AppRole.admin,
  isActive: true,
);
const draft = CourseDraft(
  title: 'Course',
  description: 'Learn',
  category: 'Mobile',
  level: 'beginner',
  price: 1200,
);

Map<String, Object?> course({
  String status = 'draft',
  int learners = 0,
  String instructorId = 'teacher1',
}) => {
  'id': 'course1',
  'title': 'Course',
  'description': 'Learn',
  'category': 'Mobile',
  'level': 'beginner',
  'status': status,
  'instructorId': instructorId,
  'instructorName': 'Instructor',
  'lessonCount': 2,
  'studentCount': learners,
  'price': 1200,
  'rev': 3,
  'thumbnailUrl': null,
};

void main() {
  late _Adapter adapter;
  late Dio dio;
  late ManagementRepository repo;
  setUp(() {
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repo = ManagementRepository(ApiAccess(dio));
  });
  tearDown(() => dio.close(force: true));

  test(
    'dashboard decodes authoritative totals, trends and top courses',
    () async {
      adapter.ok({
        'totals': {
          'courses': 1,
          'publishedCourses': 1,
          'students': 2,
          'enrollments': 2,
          'completionPercent': 50,
          'revenue': 2400,
          'averageRating': 4.5,
          'submissionsToGrade': 1,
        },
        'daily': [
          {'date': '2026-12-29', 'enrollments': 2, 'revenue': 2400},
        ],
        'topCourses': [
          {
            'id': 'course1',
            'title': 'Course',
            'students': 2,
            'completionPercent': 50,
            'revenue': 2400,
            'ratingAverage': 4.5,
          },
        ],
      });
      final snapshot = await repo.dashboard();
      expect(snapshot.totals.students, 2);
      expect(snapshot.daily.single.revenue, 2400);
      expect(snapshot.topCourses.single.id, 'course1');
      expect(adapter.requests.single.path, '/dashboard');
      expect(adapter.requests.single.queryParameters['days'], 7);
    },
  );
  test(
    'dashboard decodes numeric aggregates and explicit null ratings',
    () async {
      adapter.ok({
        'totals': {
          'courses': '2',
          'publishedCourses': 1.0,
          'students': '3',
          'enrollments': 3,
          'completionPercent': '12.5',
          'revenue': '2400.50',
          'averageRating': null,
          'submissionsToGrade': '0',
        },
        'daily': [
          {'date': '2026-12-29', 'enrollments': '3', 'revenue': '2400.50'},
        ],
        'topCourses': [
          {
            'id': 'course1',
            'title': 'Course',
            'students': 3.0,
            'completionPercent': '12.5',
            'revenue': '2400.50',
            'ratingAverage': null,
          },
        ],
      });
      final snapshot = await repo.dashboard();
      expect(snapshot.totals.courses, 2);
      expect(snapshot.totals.revenue, 2400.5);
      expect(snapshot.totals.averageRating, isNull);
      expect(snapshot.daily.single.enrollments, 3);
      expect(snapshot.topCourses.single.rating, isNull);
    },
  );

  test(
    'dashboard malformed field logs its schema path, not raw data',
    () async {
      final logs = <String>[];
      dio.interceptors.add(ApiLogInterceptor(output: logs.add));
      adapter.ok({
        'totals': {'courses': 'private-value'},
        'daily': [],
        'topCourses': [],
      });
      await expectLater(
        repo.dashboard(),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
        ),
      );
      expect(logs.last, contains('Invalid field: totals.courses'));
      expect(logs.join(), isNot(contains('private-value')));
    },
  );

  test('instructor list scoped to own courses; admin list unscoped', () async {
    adapter.ok([course()], paged: true);
    final result = await repo.courses(
      instructor,
      1,
      query: 'Course',
      status: 'draft',
    );
    expect(result.items.single.id, 'course1');
    expect(
      adapter.requests.last.queryParameters['instructorId'],
      instructor.id,
    );
    expect(adapter.requests.last.queryParameters['q'], 'Course');
    expect(adapter.requests.last.queryParameters['status'], 'draft');
    adapter.ok([course(instructorId: 'other')], paged: true);
    expect((await repo.courses(admin, 1)).items.length, 1);
    expect(
      adapter.requests.last.queryParameters.containsKey('instructorId'),
      false,
    );
  });
  test('create, detail, patch with rev, status and delete contracts', () async {
    adapter.ok(course(), status: 201);
    final created = await repo.create(draft);
    expect(adapter.requests.last.method, 'POST');
    expect((adapter.requests.last.data as Map)['price'], 1200);
    adapter.ok(course());
    await repo.detail(created.id);
    expect(adapter.requests.last.path, '/courses/course1');
    adapter.ok(course());
    await repo.update(created, draft);
    expect(adapter.requests.last.method, 'PATCH');
    expect((adapter.requests.last.data as Map)['rev'], 3);
    adapter.ok(course(status: 'published'));
    expect(
      (await repo.changeStatus(created.id, 'published')).status,
      'published',
    );
    expect(adapter.requests.last.path, '/courses/course1/status');
    adapter.ok(null, status: 204);
    await repo.delete(created.id);
    expect(adapter.requests.last.method, 'DELETE');
  });
  test('roster uses backend percent and search', () async {
    adapter.ok([
      {
        'id': 'learner1',
        'name': 'Student',
        'email': 'student@example.test',
        'enrolledAt': '2026-12-29T00:00:00Z',
        'percent': 75,
      },
    ], paged: true);
    final learners = await repo.learners('course1', 1, query: 'Student');
    expect(learners.items.single.progress, .75);
    expect(adapter.requests.last.path, '/courses/course1/students');
    expect(adapter.requests.last.queryParameters['q'], 'Student');
  });
  test(
    'revision conflict retains the server error and blocks another save',
    () async {
      adapter.fail('REVISION_CONFLICT', 'Course changed', 409);
      final cubit = CourseEditorCubit(
        repo,
        ManagedCourseData.fromJson(course()),
      );
      await cubit.save(draft);
      expect(cubit.state.conflict, true);
      expect(cubit.state.error, 'Course changed');
      await cubit.save(draft);
      expect(adapter.requests.length, 1);
      await cubit.close();
    },
  );
  test(
    'instructor cannot mutate a course belonging to another instructor',
    () async {
      adapter.ok(course(instructorId: 'other'));
      final cubit = ManagedCourseCubit(repo, 'course1', instructor);
      await cubit.refresh();
      expect(cubit.state.verified, false);
      await cubit.changeStatus('published');
      await cubit.delete();
      expect(adapter.requests.length, 1);
      await cubit.close();
    },
  );
  test('unknown draft creation outcome blocks duplicate POST', () async {
    adapter.fail('INTERNAL_ERROR', 'Service unavailable', 500);
    final cubit = CourseEditorCubit(repo, null);
    await cubit.save(draft);
    expect(cubit.state.outcomeUnknown, true);
    await cubit.save(draft);
    expect(adapter.requests.length, 1);
    await cubit.close();
  });
  test('latest search wins over stale responses', () async {
    final first = Completer<ActivityPage<String>>();
    final second = Completer<ActivityPage<String>>();
    final cubit = ManagementListCubit<String>(
      (page, query, filter) => query == 'first' ? first.future : second.future,
    );
    final initial = cubit.search('first');
    final latest = cubit.search('second');
    second.complete(const ActivityPage(['new'], 1, false));
    await latest;
    first.complete(const ActivityPage(['old'], 1, false));
    await initial;
    expect(cubit.state.items, ['new']);
    expect(cubit.state.query, 'second');
    await cubit.close();
  });
}
