import 'dart:async';
import 'dart:math';

import '../../../networks/exception_handler/api_exception.dart';
import '../../auth/data/session_store.dart';
import '../model/course_page.dart';
import '../model/activity_page.dart';
import '../model/learning_course.dart';
import '../model/lesson_progress.dart';
import '../model/sync_pull_page.dart';
import 'course_repository.dart';

class ProgressSaveResult {
  const ProgressSaveResult({this.confirmed, this.pending = false, this.error});
  final LessonProgress? confirmed;
  final bool pending;
  final ApiException? error;
}

/// The queue is scoped to the authenticated session, persisted before any write,
/// and serialized to prevent a delayed response from deleting a newer checkpoint.
class LearningLocalRepository {
  LearningLocalRepository(this._sessions, this._courses);
  final SessionStore _sessions;
  final CourseRepository _courses;
  Future<void> _tail = Future<void>.value();

  String? get sessionId => _sessions.current?.sessionId;
  bool _isCurrent(String id) => sessionId == id;

  Future<T> _serialize<T>(Future<T> Function() callback) {
    final result = _tail.then((_) => callback());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  static String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Map<String, dynamic> _pending(Map<String, dynamic> data) =>
      Map<String, dynamic>.from(data['pending'] as Map? ?? {});

  Future<String?> pullCursor(String sessionId) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    return data?['pullCursor'] as String?;
  });

  Future<List<Map<String, dynamic>>> syncedRecords(
    String sessionId,
    String entity,
  ) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    final rows = (data?['syncRows'] as Map?)?[entity] as Map?;
    return [
      for (final row in rows?.values ?? const [])
        Map<String, dynamic>.from(row as Map),
    ];
  });

  /// Commit the entire page with its cursor in the same serialized storage write.
  /// Pending local mutations are separate and never replaced by a pull.
  Future<bool> applyPullPage(
    String sessionId,
    SyncPullPage page, {
    bool reset = false,
  }) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    if (data == null) return false;
    final tables = Map<String, dynamic>.from(
      reset ? {} : data['syncRows'] as Map? ?? {},
    );
    final articles = Map<String, dynamic>.from(data['articles'] as Map? ?? {});
    if (reset) data.remove('confirmedProgress');
    for (final change in page.changes) {
      final rows = Map<String, dynamic>.from(
        tables[change.entity] as Map? ?? {},
      );
      final previous = rows[change.id] as Map?;
      if (change.operation == 'delete') {
        rows.remove(change.id);
        if (change.entity == 'progress') {
          final lessonId = previous?['lessonId'] ?? change.record?['lessonId'];
          final confirmed = Map<String, dynamic>.from(
            data['confirmedProgress'] as Map? ?? {},
          );
          if (lessonId is String) confirmed.remove(lessonId);
          data['confirmedProgress'] = confirmed;
        }
        if (change.entity == 'lesson') articles.remove(change.id);
        if (change.entity == 'course' || change.entity == 'enrollment') {
          final courseId = change.entity == 'course'
              ? change.id
              : previous?['courseId'] ?? change.record?['courseId'];
          if (courseId is String) {
            articles.removeWhere(
              (_, row) => (row as Map)['courseId'] == courseId,
            );
          }
        }
      } else {
        final record = change.record!;
        rows[change.id] = change.entity == 'lesson'
            ? (Map<String, dynamic>.from(record)..remove('content'))
            : record;
        if (change.entity == 'progress') {
          _recordProgress(data, LessonProgress.fromJson(record));
        }
        // Never extend an existing offline entitlement from a generic sync row.
        if (change.entity == 'lesson' && record['isLocked'] == true) {
          articles.remove(change.id);
        }
      }
      tables[change.entity] = rows;
    }
    data['syncRows'] = tables;
    data['articles'] = articles;
    data['pullCursor'] = page.cursor;
    data['pullComplete'] = !page.hasMore;
    return _sessions.writeLearningData(sessionId, data);
  });

  // Offline reads require a completed pull, not a partial bootstrap. Always
  // derive membership and bookmarks from their rows, not course snapshots.
  Future<List<LearningCourse>?> cachedCourses(
    String sessionId, {
    bool enrolledOnly = false,
    bool bookmarkedOnly = false,
  }) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    if (data?['pullComplete'] != true) return null;
    final tables = data!['syncRows'] as Map;
    Iterable<Map> rows(String entity) =>
        (tables[entity] as Map?)?.values.cast<Map>() ?? const [];
    final enrollments = rows(
      'enrollment',
    ).map((row) => row['courseId']).toSet();
    final bookmarks = rows('bookmark').map((row) => row['courseId']).toSet();
    final completed = rows('progress')
        .where((row) => row['status'] == 'completed')
        .map((row) => row['lessonId'])
        .toSet();
    return [
      for (final row in rows('course'))
        if (row['status'] == 'published' &&
            (!enrolledOnly || enrollments.contains(row['id'])) &&
            (!bookmarkedOnly || bookmarks.contains(row['id'])))
          (() {
            final lessons = rows(
              'lesson',
            ).where((lesson) => lesson['courseId'] == row['id']).toList();
            final enrolled = enrollments.contains(row['id']);
            final progress = lessons.isEmpty
                ? 0
                : (100 *
                          lessons
                              .where(
                                (lesson) => completed.contains(lesson['id']),
                              )
                              .length /
                          lessons.length)
                      .round();
            return LearningCourse.fromJson({
              ...Map<String, dynamic>.from(row),
              'lessonCount': lessons.length,
              'isEnrolled': enrolled,
              'isBookmarked': bookmarks.contains(row['id']),
            }, percent: enrolled ? progress : null);
          })(),
    ];
  });

  Future<List<RemoteNote>?> cachedNotes(
    String sessionId, {
    String? lessonId,
    String query = '',
  }) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    if (data?['pullComplete'] != true) return null;
    final rows =
        ((data!['syncRows'] as Map)['note'] as Map?)?.values.cast<Map>() ??
        const <Map>[];
    return [
      for (final row in rows)
        if ((lessonId == null || row['lessonId'] == lessonId) &&
            row['body'].toString().toLowerCase().contains(
              query.trim().toLowerCase(),
            ))
          RemoteNote.fromJson(Map<String, dynamic>.from(row)),
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  });

  Future<int> pendingCount(String sessionId) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    return data == null ? 0 : _pending(data).length;
  });

  Future<Map<String, dynamic>?> pendingLesson(
    String sessionId,
    String lessonId,
  ) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    final mutation = data == null ? null : _pending(data)[lessonId];
    return mutation is Map
        ? Map<String, dynamic>.from(mutation['data'] as Map)
        : null;
  });

  Future<LessonProgress?> lastProgress(String sessionId, String lessonId) =>
      _serialize(() async {
        final data = await _sessions.readLearningData(sessionId);
        final row = (data?['confirmedProgress'] as Map?)?[lessonId] as Map?;
        if (row == null) return null;
        return LessonProgress.fromJson(Map<String, dynamic>.from(row));
      });

  void _recordProgress(Map<String, dynamic> data, LessonProgress progress) {
    final rows = Map<String, dynamic>.from(
      data['confirmedProgress'] as Map? ?? {},
    );
    final previous = rows[progress.lessonId] as Map?;
    if (previous != null &&
        DateTime.parse(
          previous['updatedAt'] as String,
        ).isAfter(progress.updatedAt)) {
      return;
    }
    rows.remove(progress.lessonId);
    rows[progress.lessonId] = {
      'lessonId': progress.lessonId,
      'positionSeconds': progress.positionSeconds,
      'status': progress.status,
      'updatedAt': progress.updatedAt.toIso8601String(),
    };
    while (rows.length > 200) {
      rows.remove(rows.keys.first);
    }
    data['confirmedProgress'] = rows;
  }

  Future<void> rememberProgress(String sessionId, LessonProgress progress) =>
      _serialize(() async {
        final data = await _sessions.readLearningData(sessionId);
        if (data == null) return;
        _recordProgress(data, progress);
        await _sessions.writeLearningData(sessionId, data);
      });

  static bool _retryable(ApiException error) =>
      error.code == 'NETWORK_ERROR' ||
      error.code == 'TIMEOUT' ||
      error.statusCode == 429 ||
      (error.statusCode ?? 0) >= 500;

  Future<ProgressSaveResult> save({
    required String sessionId,
    required String lessonId,
    required int seconds,
    required bool completed,
  }) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    if (data == null) {
      return const ProgressSaveResult(
        error: ApiException(
          code: 'TOKEN_MISSING',
          message: 'Please sign in again.',
        ),
      );
    }
    final pending = _pending(data);
    final previous = pending[lessonId] as Map?;
    final previousData = previous?['data'] as Map?;
    final done = completed || previousData?['completed'] == true;
    final mutation = <String, dynamic>{
      'mutationId': _uuid(),
      'type': 'progress.upsert',
      'data': {
        'lessonId': lessonId,
        'positionSeconds': max(0, seconds),
        'completed': done,
        'clientUpdatedAt': DateTime.now().toUtc().toIso8601String(),
      },
    };
    pending[lessonId] = mutation;
    data['pending'] = pending;
    if (!await _sessions.writeLearningData(sessionId, data)) {
      return const ProgressSaveResult(
        error: ApiException(
          code: 'TOKEN_MISSING',
          message: 'Please sign in again.',
        ),
      );
    }
    // An existing pending mutation already identifies this as an offline
    // checkpoint. Keep only the newest position and reconcile via sync/push.
    if (previous != null) return const ProgressSaveResult(pending: true);
    try {
      final result = await _courses.saveProgress(
        lessonId,
        positionSeconds: max(0, seconds),
        completed: done,
        sessionId: sessionId,
      );
      if (done && !result.completed) {
        return const ProgressSaveResult(
          pending: true,
          error: ApiException(
            code: 'INVALID_RESPONSE',
            message: 'Completion was not confirmed.',
          ),
        );
      }
      pending.remove(lessonId);
      _recordProgress(data, result);
      await _sessions.writeLearningData(sessionId, data);
      return ProgressSaveResult(confirmed: result);
    } on ApiException catch (error) {
      if (!_retryable(error) && error.code != 'INVALID_RESPONSE') {
        pending.remove(lessonId);
        await _sessions.writeLearningData(sessionId, data);
        return ProgressSaveResult(error: error);
      }
      return ProgressSaveResult(pending: true, error: error);
    }
  });

  /// Send the original id and client timestamp when retrying an offline write.
  /// Do not overwrite a newer server record on conflict.
  Future<void> flush(String sessionId) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    if (data == null) return;
    final pending = _pending(data);
    data['pending'] = pending;
    for (final entry in pending.entries.toList()) {
      if (!_isCurrent(sessionId)) return;
      try {
        final result = await _courses.syncProgress(
          sessionId: sessionId,
          mutation: Map<String, dynamic>.from(entry.value as Map),
        );
        final status = result['status'];
        if (status == 'applied' ||
            status == 'conflict' ||
            status == 'rejected') {
          if (status != 'applied') {
            data['syncMessage'] = status == 'conflict'
                ? 'A newer progress record was kept.'
                : ((result['error'] as Map?)?['message'] as String? ??
                      'A progress change was rejected.');
          }
          final record = result['record'];
          if (status != 'rejected' && record is Map) {
            try {
              final progress = LessonProgress.fromJson(
                Map<String, dynamic>.from(record),
              );
              if (progress.lessonId == entry.key) {
                _recordProgress(data, progress);
              }
            } on Object {
              // Server may omit the record; only cache validated progress.
            }
          }
          pending.remove(entry.key);
          await _sessions.writeLearningData(sessionId, data);
        } else {
          break;
        }
      } on ApiException {
        break;
      }
    }
  });

  Future<String?> syncMessage(String sessionId) => _serialize(() async {
    final data = await _sessions.readLearningData(sessionId);
    return data?['syncMessage'] as String?;
  });

  // Small articles, not media blobs, are retained under the current session.
  // Expire authorization after 24 hours; never use cache for a server denial.
  Future<void> cacheArticle(
    String sessionId,
    CourseLesson lesson,
    String courseTitle,
  ) => _serialize(() async {
    final content = lesson.content;
    if (lesson.type != 'article' ||
        lesson.isLocked ||
        content == null ||
        content.isEmpty ||
        content.length > 100000) {
      return;
    }
    final data = await _sessions.readLearningData(sessionId);
    if (data == null) return;
    final articles = Map<String, dynamic>.from(data['articles'] as Map? ?? {});
    articles.remove(lesson.id);
    articles[lesson.id] = {
      'id': lesson.id,
      'title': lesson.title,
      'courseTitle': courseTitle,
      'courseId': lesson.courseId,
      'type': lesson.type,
      'position': lesson.position,
      'durationSeconds': lesson.durationSeconds,
      'isLocked': false,
      'isPreview': lesson.isPreview,
      'content': content,
      'expiresAt': DateTime.now()
          .toUtc()
          .add(const Duration(hours: 24))
          .toIso8601String(),
    };
    while (articles.length > 12) {
      articles.remove(articles.keys.first);
    }
    data['articles'] = articles;
    await _sessions.writeLearningData(sessionId, data);
  });

  Future<CourseLesson?> cachedArticle(String sessionId, String lessonId) =>
      _serialize(() async {
        final data = await _sessions.readLearningData(sessionId);
        final row = (data?['articles'] as Map?)?[lessonId] as Map?;
        if (row == null ||
            !DateTime.parse(
              row['expiresAt'] as String,
            ).isAfter(DateTime.now())) {
          return null;
        }
        return CourseLesson.fromJson(Map<String, dynamic>.from(row));
      });

  Future<List<Map<String, dynamic>>> savedArticles(String sessionId) =>
      _serialize(() async {
        final data = await _sessions.readLearningData(sessionId);
        final rows = (data?['articles'] as Map?)?.values ?? const [];
        return [
          for (final row in rows)
            if (DateTime.parse(
              (row as Map)['expiresAt'] as String,
            ).isAfter(DateTime.now()))
              Map<String, dynamic>.from(row),
        ];
      });

  Future<void> removeArticle(String sessionId, String id) =>
      _serialize(() async {
        final data = await _sessions.readLearningData(sessionId);
        if (data == null) return;
        final rows = Map<String, dynamic>.from(data['articles'] as Map? ?? {});
        rows.remove(id);
        data['articles'] = rows;
        await _sessions.writeLearningData(sessionId, data);
      });

  Future<void> removeCourseArticles(String sessionId, String courseId) =>
      _serialize(() async {
        final data = await _sessions.readLearningData(sessionId);
        if (data == null) return;
        final rows = Map<String, dynamic>.from(data['articles'] as Map? ?? {});
        rows.removeWhere((_, row) => (row as Map)['courseId'] == courseId);
        data['articles'] = rows;
        await _sessions.writeLearningData(sessionId, data);
      });
}
