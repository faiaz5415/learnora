import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../features/auth/data/session_store.dart';
import '../../features/auth/repository/auth_repository.dart';
import '../endpoints.dart';

enum SocketPhase { offline, connecting, ready }

class RealtimeEvent {
  const RealtimeEvent(this.type, this.data);
  final String type;
  final Map<String, dynamic> data;

  factory RealtimeEvent.fromJson(Map<String, dynamic> json) => RealtimeEvent(
    json['type'] as String,
    json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : const {},
  );
}

/// One foreground socket for the signed-in session. REST remains usable
/// when this connection is unavailable. No tokens or message bodies in logs.
class RealtimeService {
  RealtimeService(this._sessions, this._auth);
  final SessionStore _sessions;
  final AuthRepository _auth;
  final _events = StreamController<RealtimeEvent>.broadcast();
  final _phases = StreamController<SocketPhase>.broadcast();
  Stream<RealtimeEvent> get events => _events.stream;
  Stream<SocketPhase> get phases => _phases.stream;
  SocketPhase _phase = SocketPhase.offline;
  SocketPhase get phase => _phase;
  String? _sessionId, _sentToken;
  bool _foreground = false, _connecting = false, _refreshing = false;
  int _generation = 0, _failures = 0;
  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnect, _heartbeat, _authTimeout;
  final Map<String, int> _courses = {};
  DateTime? _lastFrame;

  bool _valid(int generation) =>
      generation == _generation &&
      _foreground &&
      _sessionId != null &&
      _sessions.current?.sessionId == _sessionId;

  void _setPhase(SocketPhase phase) {
    if (_phase == phase) return;
    _phase = phase;
    _phases.add(phase);
    if (kDebugMode) debugPrint('WS | ${phase.name.toUpperCase()}');
  }

  void start(String sessionId) {
    if (_sessionId == sessionId && _foreground) return;
    if (_sessionId != sessionId) {
      stop();
      _sessionId = sessionId;
    }
    _foreground = true;
    unawaited(_connect());
  }

  void pause() {
    _foreground = false;
    _disconnect();
  }

  void resume() {
    final id = _sessionId;
    if (id != null && _sessions.current?.sessionId == id) {
      _foreground = true;
      unawaited(_connect());
    }
  }

  void stopIfSession(String id) {
    if (_sessionId == id) stop();
  }

  void stop() {
    _foreground = false;
    _sessionId = null;
    _courses.clear();
    _failures = 0;
    _disconnect();
  }

  void reconnect() {
    if (!_foreground) return;
    _disconnect();
    unawaited(_connect());
  }

  void _disconnect() {
    _generation++;
    _connecting = false;
    _refreshing = false;
    _sentToken = null;
    _reconnect?.cancel();
    _heartbeat?.cancel();
    _authTimeout?.cancel();
    _reconnect = null;
    final sub = _subscription;
    _subscription = null;
    if (sub != null) unawaited(sub.cancel());
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      unawaited(socket.close().then<void>((_) {}, onError: (Object _) {}));
    }
    _setPhase(SocketPhase.offline);
  }

  Future<void> _connect({bool forceRefresh = false}) async {
    if (_connecting || _socket != null || !_foreground || _sessionId == null) {
      return;
    }
    final generation = ++_generation;
    if (!_valid(generation)) return;
    _connecting = true;
    _setPhase(SocketPhase.connecting);
    try {
      var session = _sessions.current!;
      if (forceRefresh ||
          !session.accessTokenExpiresAt.isAfter(
            DateTime.now().toUtc().add(const Duration(seconds: 30)),
          )) {
        session = await _auth.refresh();
      }
      if (!_valid(generation)) return;
      final uri = Uri.parse(Endpoints.webSocketUrl);
      if (uri.scheme != 'wss' && !(kDebugMode && uri.scheme == 'ws')) {
        throw const FormatException('Invalid WebSocket URL');
      }
      final connecting = WebSocket.connect(uri.toString());
      // A connection that completes after a timeout or sign-out is closed.
      unawaited(
        connecting.then<void>((socket) {
          if (!_valid(generation)) {
            unawaited(
              socket.close().then<void>((_) {}, onError: (Object _) {}),
            );
          }
        }, onError: (Object _) {}),
      );
      final socket = await connecting.timeout(const Duration(seconds: 10));
      if (!_valid(generation)) {
        await socket.close();
        return;
      }
      _socket = socket;
      _lastFrame = DateTime.now();
      _subscription = socket.listen(
        (frame) => _receive(generation, frame),
        onError: (Object _) => _lost(generation, socket.closeCode),
        onDone: () => _lost(generation, socket.closeCode),
        cancelOnError: true,
      );
      _authenticate(session.accessToken);
      if (!_valid(generation)) return;
      _heartbeat = Timer.periodic(
        const Duration(seconds: 15),
        (_) => unawaited(_tick(generation)),
      );
    } on Object {
      if (_valid(generation)) _lost(generation, null);
    } finally {
      if (generation == _generation) _connecting = false;
    }
  }

  void _authenticate(String token) {
    _sentToken = token;
    _setPhase(SocketPhase.connecting);
    final generation = _generation;
    _send('auth', {'token': token});
    if (!_valid(generation) || _socket == null) return;
    _authTimeout?.cancel();
    _authTimeout = Timer(
      const Duration(seconds: 10),
      () => _lost(generation, null),
    );
  }

  void _receive(int generation, dynamic frame) {
    if (!_valid(generation) || frame is! String) return;
    _lastFrame = DateTime.now();
    try {
      final event = RealtimeEvent.fromJson(
        Map<String, dynamic>.from(jsonDecode(frame) as Map),
      );
      if (kDebugMode) debugPrint('WS | RX ${event.type}');
      if (event.type == 'auth.ok') {
        if (event.data['userId'] != _sessions.current?.user.id) {
          _lost(generation, null);
          return;
        }
        _authTimeout?.cancel();
        _failures = 0;
        _setPhase(SocketPhase.ready);
        for (final course in _courses.keys) {
          _send('course.subscribe', {'courseId': course});
        }
      } else if (event.type == 'error') {
        final code = event.data['code'];
        if (code == 'TOKEN_EXPIRED') {
          _lost(generation, 4401);
          return;
        }
        if (code == 'SESSION_REVOKED') {
          _lost(generation, 4403);
          return;
        }
      }
      if (_phase == SocketPhase.ready) _events.add(event);
    } on Object {
      // Malformed event does not corrupt local state or print payload.
    }
  }

  Future<void> _tick(int generation) async {
    if (!_valid(generation)) {
      if (generation == _generation) stop();
      return;
    }
    if (_lastFrame != null &&
        DateTime.now().difference(_lastFrame!) > const Duration(seconds: 45)) {
      _lost(generation, null);
      return;
    }
    if (_refreshing) return;
    try {
      var session = _sessions.current!;
      if (!session.accessTokenExpiresAt.isAfter(
        DateTime.now().toUtc().add(const Duration(seconds: 30)),
      )) {
        _refreshing = true;
        session = await _auth.refresh();
      }
      if (!_valid(generation)) return;
      if (_sentToken != session.accessToken) _authenticate(session.accessToken);
      if (_phase == SocketPhase.ready) _send('ping', const {});
    } on Object {
      if (_valid(generation)) _lost(generation, null);
    } finally {
      if (generation == _generation) _refreshing = false;
    }
  }

  void _lost(int generation, int? closeCode) {
    if (generation != _generation) return;
    final id = _sessionId;
    _disconnect();
    if (closeCode == 4403 && id != null) {
      stop();
      unawaited(
        _sessions
            .invalidateIfCurrent(
              id,
              'Your session has ended. Please sign in again.',
            )
            .catchError((Object _) {}),
      );
      return;
    }
    if (!_foreground || id == null || _sessions.current?.sessionId != id) {
      return;
    }
    final delay = min(30, 1 << min(_failures, 5));
    _failures++;
    // Refresh on authentication rejection, bounded by backoff.
    _reconnect = Timer(
      Duration(milliseconds: delay * 1000 + Random().nextInt(300)),
      () => unawaited(_connect(forceRefresh: closeCode == 4401)),
    );
  }

  void _send(String type, Map<String, dynamic> data) {
    try {
      _socket?.add(jsonEncode({'type': type, 'data': data}));
      if (kDebugMode) debugPrint('WS | TX $type');
    } on Object {
      _lost(_generation, null);
    }
  }

  void subscribeCourse(String courseId) {
    final count = _courses[courseId] ?? 0;
    _courses[courseId] = count + 1;
    if (count == 0 && phase == SocketPhase.ready) {
      _send('course.subscribe', {'courseId': courseId});
    }
  }

  void unsubscribeCourse(String courseId) {
    final count = _courses[courseId] ?? 0;
    if (count <= 1) {
      _courses.remove(courseId);
      if (count == 1 && phase == SocketPhase.ready) {
        _send('course.unsubscribe', {'courseId': courseId});
      }
    } else {
      _courses[courseId] = count - 1;
    }
  }

  void typing(String courseId) {
    if (phase == SocketPhase.ready && _courses.containsKey(courseId)) {
      _send('typing', {'courseId': courseId});
    }
  }

  Future<void> dispose() async {
    stop();
    await _events.close();
    await _phases.close();
  }
}
