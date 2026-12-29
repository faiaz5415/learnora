import 'package:dio/dio.dart';

import '../../../networks/api_access.dart';
import '../../../networks/dio/auth_interceptor.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../model/course_page.dart';
import '../model/learning_course.dart';
import '../model/lesson_progress.dart';
import '../model/sync_pull_page.dart';

class CourseRepository {
  CourseRepository(this._api);
  final ApiAccess _api;

  Future<CoursePage> catalog({
    int page = 1,
    int limit = 20,
    String query = '',
    String category = '',
    String level = '',
    String sort = 'popular',
  }) => _api.request<CoursePage>(
    method: 'GET',
    path: Endpoints.courses,
    query: {
      'page': page,
      'limit': limit,
      'sort': sort,
      'status': 'published',
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (category.isNotEmpty) 'category': category,
      if (level.isNotEmpty) 'level': level,
    },
    decode: (_) => throw const FormatException('Missing page metadata'),
    decodeWithMeta: (data, meta) => CoursePage.fromJson(data, meta),
  );

  Future<CoursePage> enrolled({
    int page = 1,
    int limit = 20,
    String query = '',
  }) => _api.request<CoursePage>(
    method: 'GET',
    path: Endpoints.myCourses,
    query: {
      'page': page,
      'limit': limit,
      if (query.trim().isNotEmpty) 'q': query.trim(),
    },
    decode: (_) => throw const FormatException('Missing page metadata'),
    decodeWithMeta: (data, meta) =>
        CoursePage.fromJson(data, meta, enrolled: true),
  );

  Future<LearningCourse> detail(String id) => _api.request(
    method: 'GET',
    path: Endpoints.course(id),
    decode: (data) =>
        LearningCourse.fromJson(Map<String, dynamic>.from(data as Map)),
  );

  Future<List<CourseLesson>> lessons(String id) => _api.request(
    method: 'GET',
    path: Endpoints.lessons(id),
    decode: (data) =>
        (data as List)
            .map(
              (item) =>
                  CourseLesson.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList()
          ..sort((a, b) => a.position.compareTo(b.position)),
  );

  Future<void> enroll(String id) => _api.request<void>(
    method: 'POST',
    path: Endpoints.enroll(id),
    decode: (data) {
      if (data is! Map || data['courseId'] != id) {
        throw const ApiException(
          code: 'INVALID_RESPONSE',
          message: 'Enrollment could not be confirmed.',
        );
      }
    },
  );

  Future<void> leave(String id) => _api.request<void>(
    method: 'DELETE',
    path: Endpoints.enroll(id),
    decode: (_) {},
  );

  Future<CourseLesson> lesson(String id) => _api.request<CourseLesson>(
    method: 'GET',
    path: Endpoints.lesson(id),
    decode: (data) =>
        CourseLesson.fromJson(Map<String, dynamic>.from(data as Map)),
  );

  Future<CourseProgress> progress(String courseId) =>
      _api.request<CourseProgress>(
        method: 'GET',
        path: Endpoints.courseProgress(courseId),
        decode: (data) =>
            CourseProgress.fromJson(Map<String, dynamic>.from(data as Map)),
      );

  Future<LessonProgress> saveProgress(
    String lessonId, {
    required int positionSeconds,
    required bool completed,
    String? sessionId,
  }) => _api.request<LessonProgress>(
    method: 'PUT',
    path: Endpoints.lessonProgress(lessonId),
    options: sessionId == null
        ? null
        : Options(extra: {AuthInterceptor.sessionKey: sessionId}),
    body: {'positionSeconds': positionSeconds, 'completed': completed},
    decode: (data) {
      final result = LessonProgress.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      if (result.lessonId != lessonId) {
        throw const FormatException('Unexpected lesson progress');
      }
      return result;
    },
  );

  Future<LessonPlayback> playback(String lessonId) =>
      _api.request<LessonPlayback>(
        method: 'GET',
        path: Endpoints.playback(lessonId),
        decode: (data) =>
            LessonPlayback.fromJson(Map<String, dynamic>.from(data as Map)),
      );

  Future<SyncPullPage> pullChanges(String sessionId, {String? cursor}) =>
      _api.request<SyncPullPage>(
        method: 'GET',
        path: Endpoints.syncPull,
        options: Options(extra: {AuthInterceptor.sessionKey: sessionId}),
        query: {if (cursor != null) 'cursor': cursor, 'limit': 100},
        decode: (data) =>
            SyncPullPage.fromJson(Map<String, dynamic>.from(data as Map)),
      );

  // Bind delayed offline writes to the session that created them.
  Future<Map<String, dynamic>> syncProgress({
    required String sessionId,
    required Map<String, dynamic> mutation,
  }) => _api.request<Map<String, dynamic>>(
    method: 'POST',
    path: Endpoints.syncPush,
    options: Options(extra: {AuthInterceptor.sessionKey: sessionId}),
    body: {
      'mutations': [mutation],
    },
    decode: (data) {
      final results = (data as Map)['results'] as List;
      if (results.length != 1 ||
          (results.single as Map)['mutationId'] != mutation['mutationId']) {
        throw const FormatException('Unexpected sync acknowledgment');
      }
      return Map<String, dynamic>.from(results.single as Map);
    },
  );
}
