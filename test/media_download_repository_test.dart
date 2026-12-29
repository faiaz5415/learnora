import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/data/session_store.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/student/bloc/lesson_cubit.dart';
import 'package:learnora/features/student/model/course_page.dart';
import 'package:learnora/features/student/model/learning_course.dart';
import 'package:learnora/features/student/model/lesson_progress.dart';
import 'package:learnora/features/student/model/saved_media.dart';
import 'package:learnora/features/student/repository/course_repository.dart';
import 'package:learnora/features/student/repository/learning_local_repository.dart';
import 'package:learnora/features/student/repository/media_download_repository.dart';
import 'package:learnora/networks/exception_handler/api_exception.dart';

class _Courses implements CourseRepository {
  bool isCourseEnrolled = true;
  bool offline = false;
  bool locked = false;
  String mediaId = 'media';
  int playbackCalls = 0;
  String kind = 'video';
  int fileSize = 4;
  Completer<void>? lessonGate;

  @override
  Future<CourseLesson> lesson(String id) async {
    await lessonGate?.future;
    if (offline) {
      throw const ApiException(code: 'NETWORK_ERROR', message: 'Offline');
    }
    return CourseLesson(
      id: id,
      title: 'Lesson',
      type: kind,
      position: 1,
      durationSeconds: 60,
      isLocked: locked,
      isPreview: false,
      courseId: 'course',
      mediaId: mediaId,
    );
  }

  @override
  Future<LearningCourse> detail(String id) async => LearningCourse(
    id: id,
    title: 'Course',
    category: 'Study',
    level: 'Beginner',
    cover: '',
    instructor: 'Teacher',
    lessonCount: 1,
    price: 0,
    rating: 0,
    ratingCount: 0,
    studentCount: 1,
    description: '',
    isEnrolled: isCourseEnrolled,
  );

  @override
  Future<CourseProgress> progress(String courseId) async => CourseProgress(
    courseId: courseId,
    totalLessons: 1,
    completedLessons: 0,
    percent: 0,
    lessons: const {},
  );

  @override
  Future<LessonPlayback> playback(String lessonId) async {
    playbackCalls++;
    return LessonPlayback(
      lessonId: lessonId,
      kind: kind,
      mimeType: kind == 'audio' ? 'audio/mpeg' : 'video/mp4',
      url: 'https://example.test/stream?token=signed-$playbackCalls',
      hlsUrl: 'https://example.test/master.m3u8',
      sizeBytes: fileSize,
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      resumeAtSeconds: 7,
      durationSeconds: 60,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MediaAdapter implements HttpClientAdapter {
  int calls = 0;
  bool expireFirst = false;
  List<int> bytes = [1, 2, 3, 4];
  String mime = 'video/mp4';
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    calls++;
    if (expireFirst && calls == 1) {
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'error': {'code': 'MEDIA_URL_EXPIRED', 'message': 'Expired'},
        }),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: {
        Headers.contentTypeHeader: [mime],
        Headers.contentLengthHeader: [bytes.length.toString()],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

AuthSession _session(String id) => AuthSession(
  user: AuthUser(
    id: id,
    name: 'Student',
    email: '$id@example.test',
    role: AppRole.student,
    isActive: true,
  ),
  accessToken: 'test-access',
  refreshToken: 'test-refresh',
  sessionId: id,
  accessTokenExpiresAt: DateTime.utc(2030),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late SessionStore sessions;
  late _Courses courses;
  late _MediaAdapter adapter;
  late Dio dio;
  late MediaDownloadRepository downloads;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('learnora-media-test-');
    FlutterSecureStorage.setMockInitialValues({});
    sessions = SessionStore(const FlutterSecureStorage());
    await sessions.save(_session('session-a'));
    courses = _Courses();
    adapter = _MediaAdapter();
    dio = Dio()..httpClientAdapter = adapter;
    downloads = MediaDownloadRepository(
      sessions,
      courses,
      root: () async => directory,
      client: dio,
    );
  });

  tearDown(() async {
    dio.close(force: true);
    await directory.delete(recursive: true);
  });

  test(
    'original stream is saved atomically; a new repository can open the file offline',
    () async {
      await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
      expect(downloads.task?.phase, MediaDownloadPhase.saved);
      expect(adapter.last?.uri.path, '/stream');
      expect(adapter.last?.headers.containsKey('Authorization'), isFalse);
      final saved = (await downloads.find('session-a', 'lesson'))!;
      expect(saved.bytes, 4);
      expect(await saved.file.readAsBytes(), [1, 2, 3, 4]);
      expect(saved.resumeSeconds, 7);

      final restarted = MediaDownloadRepository(
        sessions,
        courses,
        root: () async => directory,
        client: dio,
      );
      courses.offline = true;
      final local = LearningLocalRepository(sessions, courses);
      final cubit = LessonCubit(
        courses,
        'lesson',
        enrolled: true,
        local: local,
        downloads: restarted,
        openSaved: true,
      );
      await cubit.load();
      expect(cubit.state.cached, isTrue);
      expect(cubit.state.savedMedia?.file.path, saved.file.path);
      expect(cubit.state.resumeSeconds, 7);
      expect(adapter.calls, 1);
      await cubit.close();
    },
  );

  test('audio saves a local file with a playable audio extension', () async {
    courses.kind = 'audio';
    adapter.mime = 'audio/mpeg';
    await downloads.download('session-a', 'audio', 'Course', 'Audio');
    final saved = await downloads.find('session-a', 'audio');
    expect(saved?.isAudio, isTrue);
    expect(saved?.file.path.endsWith('.mp3'), isTrue);
  });

  test('expired signed URL gets one fresh playback request', () async {
    adapter.expireFirst = true;
    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    expect(downloads.task?.phase, MediaDownloadPhase.saved);
    expect(courses.playbackCalls, 2);
    expect(adapter.last?.uri.queryParameters['token'], 'signed-2');
  });

  test('size mismatch is rejected and removes incomplete data', () async {
    adapter.bytes = [1, 2];
    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    expect(downloads.task?.phase, MediaDownloadPhase.failed);
    expect(await downloads.list('session-a'), isEmpty);
  });

  test('preview without enrollment cannot download', () async {
    courses.isCourseEnrolled = false;
    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    expect(downloads.task?.phase, MediaDownloadPhase.failed);
    expect(adapter.calls, 0);
    expect(await downloads.list('session-a'), isEmpty);
  });

  test('changed media or revoked enrollment removes the old file', () async {
    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    courses.mediaId = 'replacement';
    expect(
      await downloads.revalidate('session-a', await courses.lesson('lesson')),
      isNull,
    );
    expect(await downloads.list('session-a'), isEmpty);

    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    courses.isCourseEnrolled = false;
    final cubit = LessonCubit(
      courses,
      'lesson',
      enrolled: true,
      local: LearningLocalRepository(sessions, courses),
      downloads: downloads,
      openSaved: true,
    );
    await cubit.load();
    expect(cubit.state.savedMedia, isNull);
    expect(cubit.state.error?.code, 'NOT_ENROLLED');
    expect(await downloads.list('session-a'), isEmpty);
    await cubit.close();
  });

  test(
    'session switch hides old media and cleanup physically deletes it',
    () async {
      await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
      final saved = (await downloads.find('session-a', 'lesson'))!;
      await sessions.save(_session('session-b'));
      expect(await downloads.list('session-a'), isEmpty);
      expect(await downloads.find('session-b', 'lesson'), isNull);
      await downloads.purgeOtherSessions('session-b');
      expect(await saved.file.exists(), isFalse);
    },
  );

  test('expired lease is not playable', () async {
    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    final saved = (await downloads.find('session-a', 'lesson'))!;
    final index = File(
      '${saved.file.parent.path}${Platform.pathSeparator}media.json',
    );
    final json = Map<String, dynamic>.from(
      jsonDecode(await index.readAsString()) as Map,
    );
    json['expiresAt'] = DateTime.now()
        .subtract(const Duration(seconds: 1))
        .toIso8601String();
    await index.writeAsString(jsonEncode(json));
    expect(await downloads.find('session-a', 'lesson'), isNull);
    expect(await downloads.list('session-a'), isEmpty);
    expect(await saved.file.exists(), isFalse);
  });

  test('truncated local file is not playable', () async {
    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    final saved = (await downloads.find('session-a', 'lesson'))!;
    await saved.file.writeAsBytes([1]);
    expect(await downloads.find('session-a', 'lesson'), isNull);
    expect(await downloads.list('session-a'), isEmpty);
  });

  test('cancel while fetching authorization never commits a file', () async {
    courses.lessonGate = Completer<void>();
    final transfer = downloads.download(
      'session-a',
      'lesson',
      'Course',
      'Lesson',
    );
    downloads.cancel('session-a');
    courses.lessonGate!.complete();
    await transfer;
    expect(downloads.task?.phase, MediaDownloadPhase.cancelled);
    expect(adapter.calls, 0);
    expect(await downloads.list('session-a'), isEmpty);
  });

  test(
    'offline playback resumes at stored confirmed progress, not download time',
    () async {
      await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
      final local = LearningLocalRepository(sessions, courses);
      await local.rememberProgress(
        'session-a',
        LessonProgress(
          lessonId: 'lesson',
          positionSeconds: 27,
          status: 'in_progress',
          updatedAt: DateTime.now(),
        ),
      );
      courses.offline = true;
      final cubit = LessonCubit(
        courses,
        'lesson',
        enrolled: true,
        local: local,
        downloads: downloads,
        openSaved: true,
      );
      await cubit.load();
      expect(cubit.state.resumeSeconds, 27);
      expect(cubit.state.savedMedia, isNotNull);
      await cubit.close();
    },
  );

  test('deleting a download removes the local file', () async {
    await downloads.download('session-a', 'lesson', 'Course', 'Lesson');
    final saved = (await downloads.find('session-a', 'lesson'))!;
    await downloads.remove('session-a', 'lesson');
    expect(await saved.file.exists(), isFalse);
    expect(await downloads.list('session-a'), isEmpty);
  });
}
