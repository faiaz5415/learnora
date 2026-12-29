import 'package:dio/dio.dart';

import '../../../networks/api_access.dart';
import '../../../networks/dio/auth_interceptor.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../auth/data/session_store.dart';
import '../../auth/model/auth_session.dart';
import '../../student/model/activity_page.dart';
import '../model/managed_quiz.dart';
import '../model/remote_management.dart';

class ManagedQuizRepository {
  ManagedQuizRepository(this._api, this._sessions);
  final ApiAccess _api;
  final SessionStore _sessions;

  Options _options(ManagedCourseData course) {
    final session = _sessions.current;
    final user = session?.user;
    if (session == null ||
        user == null ||
        !user.isActive ||
        (user.role != AppRole.admin &&
            (user.role != AppRole.instructor ||
                course.instructorId != user.id))) {
      throw const ApiException(
        code: 'FORBIDDEN',
        message: 'You cannot manage assessments for this course.',
      );
    }
    return Options(extra: {AuthInterceptor.sessionKey: session.sessionId});
  }

  Map<String, dynamic> _map(Object? value) =>
      Map<String, dynamic>.from(value as Map);

  ManagedQuiz _quiz(Object? data, ManagedCourseData course, {String? id}) {
    final quiz = ManagedQuiz.fromJson(_map(data));
    if (quiz.courseId != course.id || (id != null && quiz.id != id)) {
      throw const FormatException('Unexpected quiz identity');
    }
    return quiz;
  }

  Future<List<ManagedQuiz>> list(ManagedCourseData course) async =>
      _api.request(
        method: 'GET',
        path: Endpoints.quizzes(course.id),
        expectedStatus: 200,
        options: _options(course),
        decode: (data) =>
            (data as List).map((row) => _quiz(row, course)).toList(),
      );

  Future<ManagedQuiz> create(
    ManagedCourseData course,
    ManagedQuizDraft draft,
  ) async => _api.request(
    method: 'POST',
    path: Endpoints.quizzes(course.id),
    expectedStatus: 201,
    options: _options(course),
    body: draft.toJson(),
    decode: (data) => _quiz(data, course),
  );

  Future<ManagedQuiz> update(
    ManagedCourseData course,
    String quizId,
    ManagedQuizDraft draft,
  ) async => _api.request(
    method: 'PATCH',
    path: Endpoints.quiz(quizId),
    expectedStatus: 200,
    options: _options(course),
    body: draft.toJson(),
    decode: (data) => _quiz(data, course, id: quizId),
  );

  Future<void> delete(ManagedCourseData course, String quizId) async =>
      _api.request<void>(
        method: 'DELETE',
        path: Endpoints.quiz(quizId),
        expectedStatus: 204,
        options: _options(course),
        decode: (_) {},
      );

  Future<List<ManagedQuizQuestion>> questions(
    ManagedCourseData course,
    String quizId,
  ) async => _api.request(
    method: 'GET',
    path: Endpoints.quizQuestions(quizId),
    expectedStatus: 200,
    options: _options(course),
    decode: (data) => (data as List)
        .map((row) => ManagedQuizQuestion.fromJson(_map(row)))
        .toList(),
  );

  Future<ActivityPage<ManagedQuizResult>> results(
    ManagedCourseData course,
    String quizId,
    int page,
  ) async => _api.request(
    method: 'GET',
    path: Endpoints.quizResults(quizId),
    expectedStatus: 200,
    options: _options(course),
    query: {'page': page, 'limit': 20},
    decode: (_) => throw const FormatException('Missing result pagination'),
    decodeWithMeta: (data, meta) =>
        ActivityPage.fromJson(data, meta, ManagedQuizResult.fromJson),
  );
}
