import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/realtime/realtime_service.dart';
import 'course_repository.dart';
import 'learning_local_repository.dart';
import 'media_download_repository.dart';

/// One foreground worker per student session. Reconnect and change events are
/// coalesced; failed pages keep the last committed cursor for a later retry.
class LearningSyncService {
  LearningSyncService(this._local, this._courses, this._realtime, this._media);
  final LearningLocalRepository _local;
  final CourseRepository _courses;
  final RealtimeService _realtime;
  final MediaDownloadRepository _media;
  final _progressSynced = StreamController<void>.broadcast();
  Stream<void> get progressSynced => _progressSynced.stream;
  String? _session;
  bool _active = false, _running = false, _queued = false;
  int _generation = 0;
  Timer? _timer;
  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<SocketPhase>? _phases;

  void start(String id) {
    if (_session == id) return;
    stop();
    _session = id;
    _events = _realtime.events.listen((event) {
      if (event.type == 'sync.changed') unawaited(refresh());
    });
    _phases = _realtime.phases.listen((phase) {
      if (phase == SocketPhase.ready) unawaited(refresh());
    });
    resume();
  }

  void resume() {
    if (_session == null || _active) return;
    _active = true;
    _timer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => unawaited(refresh()),
    );
    unawaited(refresh());
  }

  void pause() {
    _active = false;
    _timer?.cancel();
  }

  bool _valid(int generation, String id) =>
      _active && generation == _generation && _local.sessionId == id;

  Future<void> refresh() async {
    final id = _session;
    final generation = _generation;
    if (id == null || !_valid(generation, id)) return;
    if (_running) {
      _queued = true;
      return;
    }
    _running = true;
    try {
      final pendingBefore = await _local.pendingCount(id);
      await _local.flush(id);
      if (_valid(generation, id) &&
          await _local.pendingCount(id) < pendingBefore &&
          _valid(generation, id)) {
        _progressSynced.add(null);
      }
      var cursor = await _local.pullCursor(id);
      var reset = false;
      var resetAttempted = false;
      final initialCursor = cursor;
      final visited = <String>{if (initialCursor != null) initialCursor};
      while (_valid(generation, id)) {
        final page = await (() async {
          try {
            return await _courses.pullChanges(id, cursor: cursor);
          } on ApiException catch (error) {
            if (error.code != 'INVALID_CURSOR' ||
                cursor == null ||
                resetAttempted) {
              rethrow;
            }
            resetAttempted = true;
            visited.clear();
            reset = true;
            cursor = null;
            return _courses.pullChanges(id);
          }
        })();
        if (!_valid(generation, id)) return;
        if (page.hasMore && !visited.add(page.cursor)) {
          throw const FormatException('Sync cursor did not advance');
        }
        // Revoke downloaded access before advancing the cursor. Use the old
        // enrollment row to resolve deletes whose record is null.
        final enrollments = await _local.syncedRecords(id, 'enrollment');
        for (final change in page.changes) {
          if (!_valid(generation, id)) return;
          if (change.entity == 'lesson' &&
              (change.operation == 'delete' ||
                  change.record?['isLocked'] == true)) {
            await _media.remove(id, change.id);
          } else if (change.operation == 'delete' &&
              change.entity == 'course') {
            await _media.removeCourse(id, change.id);
          } else if (change.operation == 'delete' &&
              change.entity == 'enrollment') {
            final old = enrollments
                .where((row) => row['id'] == change.id)
                .firstOrNull;
            final courseId = change.record?['courseId'] ?? old?['courseId'];
            if (courseId is String) await _media.removeCourse(id, courseId);
          }
        }
        if (!await _local.applyPullPage(id, page, reset: reset)) return;
        reset = false;
        cursor = page.cursor;
        if (!page.hasMore) break;
      }
    } on Object catch (error) {
      // No sensitive records/cursors in diagnostic output; retry next event.
      if (kDebugMode) {
        debugPrint(
          'SYNC | Pull deferred (${error is ApiException ? error.code : error.runtimeType})',
        );
      }
    } finally {
      if (generation == _generation) {
        _running = false;
        if (_queued) {
          _queued = false;
          unawaited(refresh());
        }
      }
    }
  }

  void stopIfSession(String id) {
    if (_session == id) stop();
  }

  void stop() {
    pause();
    _generation++;
    _session = null;
    _running = _queued = false;
    unawaited(_events?.cancel());
    unawaited(_phases?.cancel());
    _events = null;
    _phases = null;
  }

  Future<void> dispose() async {
    stop();
    await _progressSynced.close();
  }
}
