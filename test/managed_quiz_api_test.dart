import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/management/bloc/managed_quiz_editor_cubit.dart';
import 'package:learnora/features/management/model/managed_quiz.dart';
import 'package:learnora/features/management/model/remote_management.dart';
import 'package:learnora/features/management/repository/managed_quiz_repository.dart';
import 'package:learnora/networks/api_access.dart';
import 'package:learnora/networks/dio/auth_interceptor.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _QuizAdapter implements HttpClientAdapter {
  late RequestOptions request;
  late ResponseBody response;
  int requests = 0;

  void reply(int status, [Object? body]) {
    response = ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    requests++;
    return response;
  }

  @override
  void close({bool force = false}) {}
}

const _course = ManagedCourseData(
  id: 'course',
  title: 'Course',
  description: '',
  category: 'Dart',
  level: 'beginner',
  status: 'draft',
  instructorId: 'teacher',
  instructorName: 'Instructor',
  lessonCount: 0,
  studentCount: 0,
  price: 0,
  rev: 1,
);
const _questions = [
  ManagedQuizQuestion(
    text: 'Question?',
    options: ['A', 'B'],
    correct: [0, 1],
    explanation: 'Explanation',
    points: 2,
  ),
];
const _create = ManagedQuizDraft(
  title: 'Quiz',
  description: '',
  timeLimitSeconds: 60,
  passPercent: 80,
  maxAttempts: 2,
  questions: _questions,
);
const _update = ManagedQuizDraft(
  title: 'Quiz',
  description: '',
  timeLimitSeconds: null,
  passPercent: 80,
  maxAttempts: null,
);
const _quiz = {
  'id': 'quiz',
  'courseId': 'course',
  'title': 'Quiz',
  'description': '',
  'timeLimitSeconds': null,
  'passPercent': 80,
  'maxAttempts': null,
  'questionCount': 1,
  'totalPoints': 2,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _QuizAdapter adapter;
  late SessionStore sessions;
  late ManagedQuizRepository repository;

  Future<void> signIn(AppRole role, {String id = 'teacher'}) => sessions.save(
    AuthSession(
      user: AuthUser(
        id: id,
        name: 'Teacher',
        email: 'teacher@example.test',
        role: role,
        isActive: true,
      ),
      accessToken: 'fixture',
      refreshToken: 'fixture',
      sessionId: 'session',
      accessTokenExpiresAt: DateTime.utc(2030),
    ),
  );

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    sessions = SessionStore(const FlutterSecureStorage());
    await signIn(AppRole.instructor);
    adapter = _QuizAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    repository = ManagedQuizRepository(ApiAccess(dio), sessions);
  });

  test(
    'quiz list and create, edit, delete use exact methods and success codes',
    () async {
      adapter.reply(200, {
        'success': true,
        'data': [_quiz],
      });
      expect((await repository.list(_course)).single.id, 'quiz');
      expect(adapter.request.method, 'GET');
      adapter.reply(201, {'success': true, 'data': _quiz});
      expect((await repository.create(_course, _create)).id, 'quiz');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.path, '/courses/course/quizzes');
      expect(adapter.request.extra[AuthInterceptor.sessionKey], 'session');
      expect(adapter.request.data['questions'], [_questions.single.toJson()]);

      adapter.reply(200, {'success': true, 'data': _quiz});
      await repository.update(_course, 'quiz', _update);
      expect(adapter.request.method, 'PATCH');
      expect(adapter.request.path, '/quizzes/quiz');
      expect(adapter.request.data, {
        'title': 'Quiz',
        'description': '',
        'timeLimitSeconds': null,
        'passPercent': 80,
        'maxAttempts': null,
      });
      adapter.reply(204);
      await repository.delete(_course, 'quiz');
      expect(adapter.request.method, 'DELETE');
    },
  );

  test(
    'answer keys and paginated nullable result fields are decoded',
    () async {
      adapter.reply(200, {
        'success': true,
        'data': [
          {'id': 'question', ..._questions.single.toJson()},
        ],
      });
      expect((await repository.questions(_course, 'quiz')).single.correct, [
        0,
        1,
      ]);
      expect(adapter.request.path, '/quizzes/quiz/questions');
      adapter.reply(200, {
        'success': true,
        'data': [
          {
            'id': 'attempt',
            'userId': 'student',
            'userName': 'Learner',
            'status': 'in_progress',
            'startedAt': '2026-12-29T00:00:00Z',
            'submittedAt': null,
            'score': null,
            'totalPoints': 2,
            'percent': null,
            'passed': null,
          },
        ],
        'meta': {'page': 2, 'hasNext': true},
      });
      final result = await repository.results(_course, 'quiz', 2);
      expect(result.page, 2);
      expect(result.hasNext, true);
      expect(result.items.single.submitted, false);
      expect(result.items.single.score, isNull);
      expect(result.items.single.passed, isNull);
      expect(adapter.request.path, '/quizzes/quiz/results');
      expect(adapter.request.queryParameters, {'page': 2, 'limit': 20});
    },
  );

  test(
    'all five quiz operations preserve documented error responses',
    () async {
      final operations = <Future<Object?> Function()>[
        () => repository.create(_course, _create),
        () => repository.update(_course, 'quiz', _update),
        () async {
          await repository.delete(_course, 'quiz');
          return null;
        },
        () => repository.questions(_course, 'quiz'),
        () => repository.results(_course, 'quiz', 1),
      ];
      for (final operation in operations) {
        for (final (status, code) in [
          (401, 'TOKEN_MISSING'),
          (403, 'FORBIDDEN'),
          (404, 'NOT_FOUND'),
          (422, 'VALIDATION_ERROR'),
        ]) {
          adapter.reply(status, {
            'success': false,
            'error': {
              'code': code,
              'message': 'Server response',
              'requestId': 'fixture',
              'details': [
                {'field': 'questions.0.correct', 'message': 'Invalid answer'},
              ],
            },
          });
          await expectLater(
            operation(),
            throwsA(
              isA<ApiException>()
                  .having((e) => e.statusCode, 'status', status)
                  .having((e) => e.code, 'code', code)
                  .having((e) => e.requestId, 'request id', 'fixture')
                  .having(
                    (e) => e.fieldErrors['questions.0.correct'],
                    'field error',
                    'Invalid answer',
                  ),
            ),
          );
        }
      }
    },
  );

  test(
    'ambiguous quiz create blocks duplicate submission and non-204 delete fails',
    () async {
      final editor = ManagedQuizEditorCubit(repository, _course, null);
      addTearDown(editor.close);
      adapter.reply(200, {'success': true, 'data': _quiz});
      await editor.save(_create);
      expect(editor.state.saved, false);
      expect(editor.state.blocked, true);
      await editor.save(_create);
      expect(adapter.requests, 1);
      adapter.reply(200, {'success': true, 'data': _quiz});
      await expectLater(
        repository.delete(_course, 'quiz'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
        ),
      );
    },
  );

  test(
    'only assigned instructors and admins can request answer keys',
    () async {
      await signIn(AppRole.instructor, id: 'other');
      await expectLater(
        repository.questions(_course, 'quiz'),
        throwsA(isA<ApiException>()),
      );
      await signIn(AppRole.student);
      await expectLater(
        repository.questions(_course, 'quiz'),
        throwsA(isA<ApiException>()),
      );
      expect(adapter.requests, 0);
      await signIn(AppRole.admin, id: 'admin');
      adapter.reply(200, {'success': true, 'data': []});
      expect(await repository.questions(_course, 'quiz'), isEmpty);
    },
  );
}
