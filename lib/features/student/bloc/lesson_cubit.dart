import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../model/course_page.dart';
import '../model/lesson_progress.dart';
import '../model/saved_media.dart';
import '../repository/course_repository.dart';
import '../repository/learning_local_repository.dart';
import '../repository/media_download_repository.dart';

class LessonState {
  const LessonState({
    this.lesson,
    this.progress,
    this.playback,
    this.savedMedia,
    this.busy = true,
    this.error,
    this.saving = false,
    this.pending = false,
    this.cached = false,
    this.pendingPosition,
  });
  final CourseLesson? lesson;
  final LessonProgress? progress;
  final LessonPlayback? playback;
  final SavedMedia? savedMedia;
  final bool busy, saving, pending, cached;
  final int? pendingPosition;
  final ApiException? error;

  int get resumeSeconds =>
      pendingPosition ??
      playback?.resumeAtSeconds ??
      progress?.positionSeconds ??
      savedMedia?.resumeSeconds ??
      0;

  LessonState copyWith({
    CourseLesson? lesson,
    LessonProgress? progress,
    LessonPlayback? playback,
    bool? busy,
    bool? saving,
    bool? pending,
    bool? cached,
    int? pendingPosition,
    ApiException? error,
  }) => LessonState(
    lesson: lesson ?? this.lesson,
    progress: progress ?? this.progress,
    playback: playback ?? this.playback,
    savedMedia: savedMedia,
    busy: busy ?? this.busy,
    saving: saving ?? this.saving,
    pending: pending ?? this.pending,
    cached: cached ?? this.cached,
    pendingPosition: pendingPosition,
    error: error,
  );
}

class LessonCubit extends Cubit<LessonState> {
  LessonCubit(
    this._repository,
    this._lessonId, {
    required bool enrolled,
    LessonProgress? initialProgress,
    LearningLocalRepository? local,
    MediaDownloadRepository? downloads,
    this.openSaved = false,
    String courseTitle = '',
    this.onExitProgressSaved,
  }) : _enrolled = enrolled,
       _local = local,
       _downloads = downloads,
       _courseTitle = courseTitle,
       _sessionId = local?.sessionId,
       super(LessonState(progress: initialProgress));

  final CourseRepository _repository;
  final void Function()? onExitProgressSaved;
  final String _lessonId, _courseTitle;
  final bool _enrolled;
  final LearningLocalRepository? _local;
  final MediaDownloadRepository? _downloads;
  final bool openSaved;
  final String? _sessionId;
  bool _loading = false;
  Future<void> _saveTail = Future<void>.value();
  bool _completionRequested = false;
  bool _hasCheckpoint = false;

  bool get _sessionValid =>
      _sessionId == null || _local?.sessionId == _sessionId;

  Future<void> load() async {
    if (_loading || isClosed || !_sessionValid) return;
    _loading = true;
    final before = state;
    var confirmed = before.progress;
    emit(LessonState(progress: before.progress));
    CourseLesson? lesson;
    SavedMedia? saved;
    int? pendingPosition;
    bool pending = false;
    try {
      final local = _local;
      if (_sessionId != null && _enrolled && local != null) {
        try {
          final queued = await local.pendingLesson(_sessionId, _lessonId);
          pending = queued != null;
          pendingPosition = (queued?['positionSeconds'] as num?)?.toInt();
          _completionRequested = queued?['completed'] == true;
          confirmed ??= await local.lastProgress(_sessionId, _lessonId);
        } on Object {
          // Storage failure should not prevent online lesson access.
        }
        try {
          saved = await _downloads?.find(_sessionId, _lessonId);
        } on Object {
          /* Continue with the online stream. */
        }
      }
      final fresh = await _repository.lesson(_lessonId);
      if (isClosed || !_sessionValid) return;
      if (fresh.id != _lessonId) {
        throw const ApiException(
          code: 'INVALID_RESPONSE',
          message: 'Unexpected lesson response.',
        );
      }
      if (fresh.isLocked || (!_enrolled && !fresh.isPreview)) {
        if (_sessionId != null) {
          await _local!.removeArticle(_sessionId, _lessonId);
          await _downloads?.remove(_sessionId, _lessonId);
        }
        throw const ApiException(
          code: 'NOT_ENROLLED',
          message: 'Enroll in this course to access the lesson.',
        );
      }
      lesson = fresh;
      if (_sessionId != null && saved != null) {
        try {
          saved = await _downloads?.revalidate(_sessionId, fresh);
        } on Object {
          saved = null;
        }
      }
      if (_enrolled && (saved != null || openSaved)) {
        final id = fresh.courseId;
        if (id == null || !(await _repository.detail(id)).enrolled) {
          saved = null;
          lesson = null;
          if (_sessionId != null) {
            try {
              await _downloads?.remove(_sessionId, _lessonId);
              await _local!.removeArticle(_sessionId, _lessonId);
            } on Object {
              // Access is already denied even if cleanup fails.
            }
          }
          throw const ApiException(
            code: 'NOT_ENROLLED',
            message: 'Enroll in this course to access the lesson.',
          );
        }
      }
      if (_enrolled &&
          (before.progress == null || saved != null || openSaved) &&
          fresh.courseId != null) {
        try {
          confirmed = (await _repository.progress(
            fresh.courseId!,
          )).lessons[_lessonId];
          if (_sessionId != null && confirmed != null) {
            try {
              await _local!.rememberProgress(_sessionId, confirmed);
            } on Object {
              /* Online learning remains available. */
            }
          }
        } on ApiException {
          // The actual lesson can still open when progress is unavailable.
        }
      }
      if (_sessionId != null && _enrolled && fresh.type == 'article') {
        try {
          await _local!.cacheArticle(_sessionId, fresh, _courseTitle);
        } on Object {
          // Keep the online reader working even if storage is unavailable.
        }
      }
      final playback = fresh.type != 'article' ? await _fetchPlayback() : null;
      if (!isClosed && _sessionValid) {
        emit(
          LessonState(
            lesson: fresh,
            progress: confirmed,
            playback: playback,
            savedMedia: saved,
            busy: false,
            pending: pending,
            pendingPosition: pendingPosition,
          ),
        );
      }
    } on ApiException catch (error) {
      final offline =
          error.code == 'NETWORK_ERROR' ||
          error.code == 'TIMEOUT' ||
          (error.statusCode ?? 0) >= 500;
      if (offline && saved != null && _enrolled) {
        lesson = saved.lesson;
      }
      if (offline && lesson == null && _sessionId != null && _enrolled) {
        try {
          lesson = await _local!.cachedArticle(_sessionId, _lessonId);
        } on Object {
          /* no usable cache */
        }
      }
      if (!offline &&
          _sessionId != null &&
          (error.statusCode == 401 ||
              error.statusCode == 402 ||
              error.statusCode == 403 ||
              error.statusCode == 404 ||
              error.code == 'NOT_ENROLLED')) {
        saved = null;
        lesson = null;
        try {
          await _downloads?.remove(_sessionId, _lessonId);
          await _local!.removeArticle(_sessionId, _lessonId);
        } on Object {
          /* inaccessible cache */
        }
      }
      if (!isClosed && _sessionValid) {
        emit(
          LessonState(
            lesson: lesson,
            progress: confirmed,
            busy: false,
            pending: pending,
            pendingPosition: pendingPosition,
            savedMedia: offline ? saved : null,
            cached: offline && (lesson?.type == 'article' || saved != null),
            error: offline && (lesson?.type == 'article' || saved != null)
                ? null
                : error,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          LessonState(
            lesson: lesson,
            progress: confirmed,
            busy: false,
            error: const ApiException(
              code: 'UNKNOWN',
              message: 'Unable to open this lesson. Please try again.',
            ),
          ),
        );
      }
    } finally {
      _loading = false;
    }
  }

  Future<LessonPlayback> _fetchPlayback() async {
    final playback = await _repository.playback(_lessonId);
    if (playback.lessonId != _lessonId) {
      throw const ApiException(
        code: 'INVALID_RESPONSE',
        message: 'Unexpected media response.',
      );
    }
    return playback;
  }

  Future<LessonPlayback> renewPlayback() async {
    if (!_sessionValid || isClosed) {
      throw const ApiException(
        code: 'TOKEN_MISSING',
        message: 'Please sign in again.',
      );
    }
    return _fetchPlayback();
  }

  Future<void> syncPending() async {
    final session = _sessionId;
    final local = _local;
    if (session == null ||
        local == null ||
        state.saving ||
        isClosed ||
        !_sessionValid) {
      return;
    }
    emit(state.copyWith(saving: true, pendingPosition: state.pendingPosition));
    try {
      await local.flush(session);
      final queued = await local.pendingLesson(session, _lessonId);
      final courseId = state.lesson?.courseId;
      final confirmed = queued == null && courseId != null
          ? (await _repository.progress(courseId)).lessons[_lessonId]
          : null;
      if (confirmed != null) await local.rememberProgress(session, confirmed);
      final message = await local.syncMessage(session);
      if (!isClosed && _sessionValid) {
        emit(
          state.copyWith(
            progress: confirmed,
            saving: false,
            pending: queued != null,
            pendingPosition: (queued?['positionSeconds'] as num?)?.toInt(),
            error: message == null
                ? null
                : ApiException(code: 'SYNC_NOTICE', message: message),
          ),
        );
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            saving: false,
            pendingPosition: state.pendingPosition,
            error: error,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          state.copyWith(
            saving: false,
            pendingPosition: state.pendingPosition,
            error: const ApiException(
              code: 'STORAGE_ERROR',
              message: 'Unable to sync progress. Please retry.',
            ),
          ),
        );
      }
    }
  }

  Future<void> completeArticle() =>
      savePosition(state.resumeSeconds, completed: true);

  /// Serial checkpoints survive route exit; only server acknowledgment marks
  /// completion. A durable local entry precedes each network write.
  Future<void> savePosition(int seconds, {bool completed = false}) {
    final lesson = state.lesson;
    if (!_enrolled ||
        !_sessionValid ||
        lesson == null ||
        lesson.isLocked ||
        isClosed ||
        (lesson.type == 'article' &&
            (!completed || lesson.content?.trim().isNotEmpty != true))) {
      return Future<void>.value();
    }
    _completionRequested =
        _completionRequested || completed || state.progress?.completed == true;
    final done = _completionRequested;
    _hasCheckpoint = true;
    final result = _saveTail.then((_) async {
      if (!_sessionValid) return;
      if (!isClosed) {
        emit(
          state.copyWith(saving: true, pendingPosition: state.pendingPosition),
        );
      }
      try {
        final ProgressSaveResult outcome;
        if (_sessionId != null) {
          outcome = await _local!.save(
            sessionId: _sessionId,
            lessonId: _lessonId,
            seconds: seconds,
            completed: done,
          );
        } else {
          outcome = ProgressSaveResult(
            confirmed: await _repository.saveProgress(
              _lessonId,
              positionSeconds: seconds,
              completed: done,
            ),
          );
        }
        if (!isClosed && _sessionValid) {
          if (!outcome.pending &&
              outcome.error != null &&
              state.progress?.completed != true) {
            _completionRequested = false;
          }
          emit(
            state.copyWith(
              progress: outcome.confirmed,
              saving: false,
              pending: outcome.pending,
              pendingPosition: outcome.pending ? seconds : null,
              error: outcome.pending ? null : outcome.error,
            ),
          );
        }
      } on ApiException catch (error) {
        if (!isClosed) {
          emit(
            state.copyWith(
              saving: false,
              error: error,
              pendingPosition: state.pendingPosition,
            ),
          );
        }
      } on Object {
        if (!isClosed) {
          emit(
            state.copyWith(
              saving: false,
              pendingPosition: state.pendingPosition,
              error: const ApiException(
                code: 'STORAGE_ERROR',
                message: 'Could not save progress. Please try again.',
              ),
            ),
          );
        }
      }
    });
    _saveTail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  @override
  Future<void> close() async {
    // Do not emit after the route is disposed. Finish its last durable write
    // before refreshing the course feed; a route pop can precede disposal.
    await super.close();
    await _saveTail;
    if (_hasCheckpoint && _sessionValid) onExitProgressSaved?.call();
  }
}
