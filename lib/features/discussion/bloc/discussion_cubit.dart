import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../../networks/realtime/realtime_service.dart';
import '../model/course_message.dart';
import '../repository/discussion_repository.dart';

class DiscussionCubit extends Cubit<int> {
  DiscussionCubit(this.repository, this.realtime, this.courseId, this.userId)
    : super(0);
  final DiscussionRepository repository;
  final RealtimeService realtime;
  final String courseId, userId;
  final Map<String, CourseMessage> _messages = {};
  final Set<String> _deleted = {};
  List<CourseMessage> get messages =>
      _messages.values.toList()..sort((a, b) => b.seq.compareTo(a.seq));
  bool loading = false, sending = false, hasMore = false;
  String? error, notice, confirmedBody, typingName;
  String? _pendingId, _pendingBody;
  int? _cursor, _syncedThrough;
  bool _reload = false;
  Timer? _typingTimer;
  DateTime? _lastTyping;
  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<SocketPhase>? _phases;
  void _publish() {
    if (!isClosed) emit(state + 1);
  }

  void start() {
    _events = realtime.events.listen(_event);
    _phases = realtime.phases.listen((phase) {
      _publish();
      if (phase == SocketPhase.ready) unawaited(refresh());
    });
    realtime.subscribeCourse(courseId);
    unawaited(refresh());
  }

  void _merge(CourseMessage message) {
    if (message.courseId != courseId || _deleted.contains(message.id)) return;
    _messages[message.id] = message;
    if (_pendingId != null &&
        message.clientId == _pendingId &&
        message.userId == userId) {
      confirmedBody = _pendingBody;
      _pendingId = null;
      _pendingBody = null;
      notice = 'Message sent';
    }
  }

  void _event(RealtimeEvent event) {
    if (event.type == 'ack' && event.data['type'] == 'course.subscribe') {
      unawaited(refresh());
      return;
    }
    if (event.data['courseId'] != courseId) return;
    try {
      switch (event.type) {
        case 'message.created':
          _merge(CourseMessage.fromJson(event.data));
        case 'message.deleted':
          final id = event.data['id'] as String;
          _deleted.add(id);
          _messages.remove(id);
        case 'typing':
          if (event.data['userId'] == userId) return;
          typingName = event.data['userName'] as String? ?? 'Someone';
          _typingTimer?.cancel();
          _typingTimer = Timer(const Duration(seconds: 3), () {
            typingName = null;
            _publish();
          });
        default:
          return;
      }
      _publish();
    } on Object {
      /* Ignore malformed events; REST can refresh. */
    }
  }

  Future<void> refresh() async {
    if (isClosed) return;
    if (loading) {
      _reload = true;
      return;
    }
    loading = true;
    error = null;
    _publish();
    final previous = Map<String, CourseMessage>.of(_messages);
    try {
      // Fill the gap since the last REST snapshot, even if more than one
      // page arrived while offline. Live events are merged by message id.
      final syncedThrough = _syncedThrough;
      if (syncedThrough != null) {
        var after = syncedThrough;
        for (var i = 0; i < 25; i++) {
          final delta = await repository.history(courseId, after: after);
          if (isClosed) return;
          for (final message in delta.messages) {
            _merge(message);
          }
          if (delta.messages.isNotEmpty) {
            _syncedThrough = delta.messages.map((m) => m.seq).reduce(max);
          }
          if (!delta.hasMore) break;
          final next = delta.nextCursor;
          if (next == null || next <= after) {
            throw const ApiException(
              code: 'INVALID_RESPONSE',
              message: 'Invalid message cursor',
            );
          }
          after = next;
          if (i == 24) {
            _reload = true;
            return;
          }
        }
      }
      final page = await repository.history(courseId);
      if (isClosed) return;
      final oldest = page.messages.isEmpty
          ? null
          : page.messages.map((m) => m.seq).reduce(min);
      final ids = page.messages.map((m) => m.id).toSet();
      if (page.messages.isNotEmpty) {
        _syncedThrough = page.messages.map((m) => m.seq).reduce(max);
      }
      for (final old in previous.values) {
        if ((!page.hasMore || (oldest != null && old.seq >= oldest)) &&
            !ids.contains(old.id)) {
          _messages.remove(old.id);
        }
      }
      for (final message in page.messages) {
        _merge(message);
      }
      // Reset the older cursor to the oldest loaded message. Fetching older
      // pages from that point cannot skip history after a reconnect.
      final sorted = messages;
      _cursor = sorted.isEmpty ? page.nextCursor : sorted.last.seq;
      hasMore =
          page.hasMore &&
          (previous.isEmpty || hasMore || _cursor == page.nextCursor);
    } on ApiException catch (e) {
      error = ApiFeedback.message(e);
    } finally {
      loading = false;
      _publish();
      if (_reload && !isClosed) {
        _reload = false;
        unawaited(refresh());
      }
    }
  }

  Future<void> loadOlder() async {
    if (loading || !hasMore || _cursor == null || isClosed) return;
    loading = true;
    error = null;
    _publish();
    try {
      final page = await repository.history(courseId, before: _cursor);
      if (isClosed) return;
      for (final message in page.messages) {
        _merge(message);
      }
      hasMore =
          page.hasMore && page.nextCursor != null && page.nextCursor != _cursor;
      _cursor = page.nextCursor;
    } on ApiException catch (e) {
      error = ApiFeedback.message(e);
    } finally {
      loading = false;
      _publish();
      if (_reload && !isClosed) {
        _reload = false;
        unawaited(refresh());
      }
    }
  }

  static String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final h = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> send(String raw) async {
    final body = raw.trim();
    if (sending || body.isEmpty || isClosed) return;
    if (_pendingBody != body) {
      _pendingId = _uuid();
      _pendingBody = body;
    }
    final id = _pendingId!;
    sending = true;
    notice = null;
    confirmedBody = null;
    _publish();
    try {
      final message = await repository.send(courseId, body, id);
      if (isClosed) return;
      final confirmedByEvent = _pendingId == null;
      _merge(message);
      if (confirmedByEvent) return;
      _pendingId = null;
      _pendingBody = null;
      confirmedBody = body;
      notice = 'Message sent';
    } on ApiException catch (e) {
      if (!isClosed && _pendingId != null) {
        // A response can be lost even when the server committed the message.
        // Reuse the same id on retry and check recent history before reporting failure.
        try {
          final page = await repository.history(courseId);
          if (!isClosed) {
            for (final message in page.messages) {
              _merge(message);
            }
          }
        } on ApiException {
          /* Keep the original server error. */
        }
        if (_pendingId != null) notice = ApiFeedback.message(e);
      }
    } finally {
      sending = false;
      _publish();
    }
  }

  void typing() {
    final now = DateTime.now();
    if (_lastTyping != null &&
        now.difference(_lastTyping!) < const Duration(seconds: 2)) {
      return;
    }
    _lastTyping = now;
    realtime.typing(courseId);
  }

  Future<void> delete(CourseMessage message) async {
    if (message.userId != userId || sending || isClosed) return;
    sending = true;
    notice = null;
    confirmedBody = null;
    _publish();
    try {
      await repository.delete(message.id);
      if (!isClosed) {
        _deleted.add(message.id);
        _messages.remove(message.id);
        notice = 'Message deleted';
      }
    } on ApiException catch (e) {
      notice = ApiFeedback.message(e);
    } finally {
      sending = false;
      _publish();
    }
  }

  void clearNotice() {
    notice = null;
    confirmedBody = null;
  }

  @override
  Future<void> close() async {
    _typingTimer?.cancel();
    await _events?.cancel();
    await _phases?.cancel();
    realtime.unsubscribeCourse(courseId);
    return super.close();
  }
}
