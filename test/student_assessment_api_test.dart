import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/student/bloc/live_quiz_cubit.dart';
import 'package:learnora/features/student/model/remote_assessment.dart';
import 'package:learnora/features/student/repository/assessment_repository.dart';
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
    if (requestStream != null) await requestStream.drain<void>();
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> ok(Object? data) => {'success': true, 'data': data};
Map<String, Object?> quiz() => {
  'id': 'q',
  'title': 'Quiz',
  'description': 'Description',
  'timeLimitSeconds': 120,
  'passPercent': 60,
  'maxAttempts': 2,
  'questionCount': 1,
  'totalPoints': 5,
  'attemptsUsed': 1,
  'bestPercent': null,
};
Map<String, Object?> attempt({bool submitted = false}) => {
  'id': 'a',
  'quizId': 'q',
  'status': submitted ? 'submitted' : 'in_progress',
  'serverTime': '2026-01-01T00:00:00Z',
  'expiresAt': '2026-01-01T00:02:00Z',
  'score': 5,
  'totalPoints': 5,
  'percent': 100,
  'passed': true,
  'answers': [
    {
      'questionId': 'question',
      'selected': [0, 1],
    },
  ],
  'questions': [
    {
      'id': 'question',
      'text': 'Question',
      'points': 5,
      'options': ['A', 'B'],
      'isMultiple': true,
      'correct': [0, 1],
      'explanation': 'Explanation',
    },
  ],
};
Map<String, Object?> submission() => {
  'id': 's',
  'assignmentId': 'assignment',
  'status': 'graded',
  'isLate': true,
  'submittedAt': '2026-01-01T00:00:00Z',
  'text': 'Test',
  'score': 9,
  'feedback': 'Good',
};
Map<String, Object?> assignment() => {
  'id': 'assignment',
  'title': 'Assignment',
  'instructions': 'Instructions',
  'maxScore': 10,
  'mySubmission': submission(),
};

void main() {
  late _Adapter adapter;
  late Dio dio;
  late AssessmentRepository repo;
  setUp(() {
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = adapter;
    repo = AssessmentRepository(ApiAccess(dio));
  });
  tearDown(() => dio.close(force: true));

  test('live quiz list accepts nullable attempt and time limits', () async {
    final seededQuiz = {
      'id': '00000000-0000-4000-8000-00000000a001',
      'courseId': '00000000-0000-4000-8000-000000000001',
      'title': 'Flutter basics',
      'description': 'A short timed quiz.',
      'timeLimitSeconds': 300,
      'passPercent': 60,
      'maxAttempts': null,
      'questionCount': 3,
      'totalPoints': 3,
      'attemptsUsed': 0,
      'bestPercent': null,
      'passed': false,
    };
    adapter.body = ok([seededQuiz]);
    final result = (await repo.quizzes(
      '00000000-0000-4000-8000-000000000001',
    )).single;
    expect(result.title, 'Flutter basics');
    expect(result.maxAttempts, isNull);
    expect(result.attemptsLabel, '0 used (unlimited)');
    adapter.body = ok({...seededQuiz, 'timeLimitSeconds': null});
    expect((await repo.quiz(result.id)).timeLimitSeconds, isNull);
    adapter.body = ok([]);
    expect(await repo.quizzes('empty-course'), isEmpty);
    expect(await repo.assignments('empty-course'), isEmpty);
  });

  test(
    'quiz list, detail, start, restore, autosave and submit contracts',
    () async {
      adapter.body = ok([quiz()]);
      expect((await repo.quizzes('course')).single.id, 'q');
      expect(adapter.request.path, '/courses/course/quizzes');
      adapter.body = ok(quiz());
      expect((await repo.quiz('q')).timeLimitSeconds, 120);
      expect(adapter.request.path, '/quizzes/q');
      adapter.body = ok(attempt());
      final started = await repo.start('q');
      expect(adapter.request.path, '/quizzes/q/attempts');
      expect(adapter.request.method, 'POST');
      expect(started.serverRemaining, const Duration(minutes: 2));
      expect(started.questions.single.correct, isNull);
      expect(started.score, isNull);
      expect((await repo.attempt('a')).answers['question'], [0, 1]);
      expect(adapter.request.path, '/attempts/a');
      await repo.saveAnswers('a', {
        'question': [0, 1],
      });
      expect(adapter.request.method, 'PUT');
      expect(adapter.request.path, '/attempts/a/answers');
      expect(adapter.request.data, {
        'answers': [
          {
            'questionId': 'question',
            'selected': [0, 1],
          },
        ],
      });
      adapter.body = ok(attempt(submitted: true));
      final finalResult = await repo.submit('a', {
        'question': [0, 1],
      });
      expect(adapter.request.path, '/attempts/a/submit');
      expect(finalResult.submitted, true);
      expect(finalResult.questions.single.correct, [0, 1]);
      expect(finalResult.percent, 100);
    },
  );

  test('assignment list, detail and multipart text submission', () async {
    adapter.body = ok([assignment()]);
    expect((await repo.assignments('course')).single.id, 'assignment');
    expect(adapter.request.path, '/courses/course/assignments');
    adapter.body = ok(assignment());
    expect((await repo.assignment('assignment')).submission!.feedback, 'Good');
    expect(adapter.request.path, '/assignments/assignment');
    adapter.body = ok(submission());
    final result = await repo.submitAssignment('assignment', text: ' Test ');
    expect(adapter.request.path, '/assignments/assignment/submission');
    expect(adapter.request.method, 'POST');
    expect((adapter.request.data as FormData).fields.single.value, 'Test');
    expect(result.graded, true);
    expect(result.isLate, true);
    await expectLater(
      repo.submitAssignment('assignment', text: ' '),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'VALIDATION_ERROR'),
      ),
    );
  });

  test(
    'closed attempt preserves backend error, never fabricates a grade',
    () async {
      adapter.status = 409;
      adapter.body = {
        'success': false,
        'error': {'code': 'ATTEMPT_CLOSED', 'message': 'Attempt is closed'},
      };
      await expectLater(
        repo.saveAnswers('a', {
          'question': [0],
        }),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'ATTEMPT_CLOSED'),
        ),
      );
      expect(QuizAttempt.fromJson(attempt()).passed, isNull);
    },
  );
  test(
    'quiz save failure retains draft; retry and server result clear pending',
    () async {
      final cubit = LiveQuizCubit(
        repo,
        SessionStore(const FlutterSecureStorage()),
        'q',
      );
      addTearDown(cubit.close);
      adapter.body = ok(quiz());
      await cubit.load();
      adapter.body = ok(attempt());
      await cubit.start();
      final question = cubit.state.attempt!.questions.single;
      cubit.select(question, 0);
      expect(cubit.state.answers['question'], [1]);
      expect(cubit.state.dirty, true);
      adapter.status = 503;
      adapter.body = {
        'success': false,
        'error': {'code': 'UNAVAILABLE', 'message': 'Unavailable'},
      };
      await cubit.save();
      expect(cubit.state.dirty, true);
      expect(cubit.state.answers['question'], [1]);
      expect(cubit.state.error, isNotNull);
      adapter.status = 200;
      adapter.body = ok({
        ...attempt(),
        'answers': [
          {
            'questionId': 'question',
            'selected': [1],
          },
        ],
      });
      await cubit.save();
      expect(cubit.state.dirty, false);
      expect(cubit.state.answers['question'], [1]);
      adapter.status = 409;
      adapter.body = {
        'success': false,
        'error': {'code': 'NO_ATTEMPTS_LEFT', 'message': 'No attempts left'},
      };
      await cubit.submit();
      expect(cubit.state.attempt!.running, true);
      expect(cubit.state.attempt!.score, isNull);
      adapter.status = 200;
      adapter.body = ok(attempt(submitted: true));
      await cubit.checkStatus();
      expect(cubit.state.attempt!.submitted, true);
      expect(cubit.state.attempt!.score, 5);
    },
  );

  test('submission uploads a selected file using multipart metadata', () async {
    final directory = await Directory.systemTemp.createTemp(
      'learnora_assignment_test',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = await File(
      '${directory.path}/work.pdf',
    ).writeAsString('PDF test fixture');
    adapter.body = ok(submission());
    await repo.submitAssignment(
      'assignment',
      text: 'My answer',
      attachment: AssignmentAttachment(
        path: file.path,
        name: 'work.pdf',
        size: await file.length(),
      ),
    );
    final form = adapter.request.data as FormData;
    expect(form.fields.single.value, 'My answer');
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.filename, 'work.pdf');
  });
}
