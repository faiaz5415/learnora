import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/student/model/lesson_progress.dart';
import 'package:learnora/features/student/repository/course_repository.dart';
import 'package:learnora/features/student/repository/learning_local_repository.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _OfflineCourses implements CourseRepository {
  Map<String, dynamic>? sentMutation;
  String syncStatus = 'applied';

  @override
  Future<LessonProgress> saveProgress(
    String lessonId, {
    required int positionSeconds,
    required bool completed,
    String? sessionId,
  }) async =>
      throw const ApiException(code: 'NETWORK_ERROR', message: 'Offline');

  @override
  Future<Map<String, dynamic>> syncProgress({
    required String sessionId,
    required Map<String, dynamic> mutation,
  }) async {
    sentMutation = mutation;
    return {'mutationId': mutation['mutationId'], 'status': syncStatus};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SessionStore sessions;
  late _OfflineCourses courses;
  late LearningLocalRepository local;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    sessions = SessionStore(const FlutterSecureStorage());
    await sessions.save(
      AuthSession(
        user: const AuthUser(
          id: 'student',
          name: 'Student',
          email: 'test@example.test',
          role: AppRole.student,
          isActive: true,
        ),
        accessToken: 'test-access',
        refreshToken: 'test-refresh',
        sessionId: 's1',
        accessTokenExpiresAt: DateTime.utc(2030),
      ),
    );
    courses = _OfflineCourses();
    local = LearningLocalRepository(sessions, courses);
  });

  test('signed media metadata resolves root paths and identifies expiry', () {
    final playback = LessonPlayback(
      lessonId: 'lesson',
      kind: 'video',
      mimeType: 'video/mp4',
      url: '/api/v1/media/sample/stream?token=example',
      hlsUrl: 'https://example.test/video/master.m3u8',
      expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
      resumeAtSeconds: 12,
      durationSeconds: 60,
    );
    expect(playback.isExpiring, isTrue);
    expect(playback.mediaUri().path, '/api/v1/media/sample/stream');
    expect(playback.mediaUri().queryParameters['token'], 'example');
    expect(playback.mediaUri(adaptive: true).host, 'example.test');
  });

  test(
    'offline completion remains pending, survives repository restart, and syncs',
    () async {
      final result = await local.save(
        sessionId: 's1',
        lessonId: 'lesson',
        seconds: 48,
        completed: true,
      );
      expect(result.pending, isTrue);
      expect(result.confirmed, isNull);
      final restarted = LearningLocalRepository(sessions, courses);
      expect(await restarted.pendingCount('s1'), 1);
      expect(
        (await restarted.pendingLesson('s1', 'lesson'))?['positionSeconds'],
        48,
      );
      await restarted.flush('s1');
      expect(await restarted.pendingCount('s1'), 0);
      expect(courses.sentMutation?['type'], 'progress.upsert');
      expect((courses.sentMutation?['data'] as Map)['completed'], isTrue);
    },
  );

  test(
    'server conflict preserves server authority and reports notice',
    () async {
      await local.save(
        sessionId: 's1',
        lessonId: 'lesson',
        seconds: 12,
        completed: false,
      );
      courses.syncStatus = 'conflict';
      await local.flush('s1');
      expect(await local.pendingCount('s1'), 0);
      expect(await local.syncMessage('s1'), contains('newer'));
    },
  );

  test(
    'sign out removes pending data and prevents writes from old session',
    () async {
      await local.save(
        sessionId: 's1',
        lessonId: 'lesson',
        seconds: 12,
        completed: false,
      );
      await sessions.clear();
      expect(await local.pendingCount('s1'), 0);
      final result = await local.save(
        sessionId: 's1',
        lessonId: 'lesson',
        seconds: 20,
        completed: false,
      );
      expect(result.error?.code, 'TOKEN_MISSING');
    },
  );
}
