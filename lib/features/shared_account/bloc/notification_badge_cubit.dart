import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/realtime/realtime_service.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../auth/data/session_store.dart';
import '../repository/notification_repository.dart';

class NotificationBadgeCubit extends Cubit<int?> {
  NotificationBadgeCubit(this._repository, this._realtime, this._sessions)
    : super(null);
  final NotificationRepository _repository;
  final RealtimeService _realtime;
  final SessionStore _sessions;
  String? _session;
  bool _active = false, _loading = false, _queued = false;
  int _generation = 0;
  Timer? _timer;
  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<SocketPhase>? _phases;

  void start(String id) {
    if (_session == id && _active) return;
    stop();
    _session = id;
    _events = _realtime.events.listen((event) {
      if (event.type == 'notification.created') unawaited(refresh());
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

  Future<void> refresh() async {
    if (!_active || isClosed || _sessions.current?.sessionId != _session) {
      return;
    }
    if (_loading) {
      _queued = true;
      return;
    }
    _loading = true;
    final generation = _generation;
    try {
      final count = await _repository.unreadCount();
      if (!isClosed &&
          generation == _generation &&
          _sessions.current?.sessionId == _session) {
        emit(count);
      }
    } on ApiException {
      /* Retain the last verified count. */
    } finally {
      if (generation == _generation) {
        _loading = false;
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
    _loading = false;
    _queued = false;
    final events = _events;
    final phases = _phases;
    if (events != null) unawaited(events.cancel());
    if (phases != null) unawaited(phases.cancel());
    _events = null;
    _phases = null;
    if (!isClosed) emit(null);
  }

  @override
  Future<void> close() {
    stop();
    return super.close();
  }
}
