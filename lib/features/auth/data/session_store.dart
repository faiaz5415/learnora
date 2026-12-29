import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../model/auth_session.dart';

final class SessionInvalidation {
  const SessionInvalidation(this.message, {this.signedOut = false});
  final String message;
  final bool signedOut;
}

/// One serialized writer prevents a concurrent refresh from restoring a
/// revoked session after logout. Credentials are persisted as a single entry.
class SessionStore {
  SessionStore(this._storage, {this.onSessionEnded});

  final void Function(String sessionId)? onSessionEnded;

  final FlutterSecureStorage _storage;
  static const _key = 'learnora.auth.session.v1';
  static const _learningKey = 'learnora.learning.local.v1';
  static const _assessmentKey = 'learnora.assessment.attempts.v1';
  AuthSession? _current;
  AuthSession? get current => _current;

  void _notifyEnded(String id) {
    try {
      onSessionEnded?.call(id);
    } on Object {
      // Revoking credentials must not depend on cleanup of cached files.
    }
  }

  Future<void> _tail = Future<void>.value();
  final _invalidations = StreamController<SessionInvalidation>.broadcast();
  Stream<SessionInvalidation> get invalidations => _invalidations.stream;

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<AuthSession?> restore() => _serialize(() async {
    final raw = await _storage.read(key: _key);
    _current = null;
    if (raw == null) return null;
    try {
      _current = AuthSession.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
      return _current;
    } on Object {
      await _storage.delete(key: _key);
      await _storage.delete(key: _learningKey);
      await _storage.delete(key: _assessmentKey);
      return null;
    }
  });

  Future<void> save(AuthSession session) => _serialize(() => _write(session));

  Future<void> _write(AuthSession session) async {
    final previousId = _current?.sessionId;
    if (previousId != session.sessionId) {
      await _storage.delete(key: _learningKey);
      await _storage.delete(key: _assessmentKey);
    }
    await _storage.write(key: _key, value: jsonEncode(session.toJson()));
    _current = session;
    if (previousId != null && previousId != session.sessionId) {
      _notifyEnded(previousId);
    }
  }

  Future<bool> replaceIfCurrent(
    AuthSession expected,
    AuthSession next, {
    bool preserveUser = false,
  }) => _serialize(() async {
    if (_current?.sessionId != expected.sessionId ||
        _current?.accessToken != expected.accessToken) {
      return false;
    }
    await _write(preserveUser ? next.withUser(_current!.user) : next);
    return true;
  });

  Future<bool> updateUserIfCurrent(String sessionId, AuthUser user) =>
      _serialize(() async {
        final session = _current;
        if (session == null ||
            session.sessionId != sessionId ||
            session.user.id != user.id) {
          return false;
        }
        await _write(session.withUser(user));
        return true;
      });

  Future<void> clear() => _serialize(() async {
    final ended = _current?.sessionId;
    _current = null;
    if (ended != null) _notifyEnded(ended);
    await _storage.delete(key: _key);
    await _storage.delete(key: _learningKey);
    await _storage.delete(key: _assessmentKey);
  });

  Future<void> invalidateIfCurrent(
    String sessionId,
    String message, {
    bool signedOut = false,
  }) => _serialize(() async {
    if (_current?.sessionId != sessionId) return;
    _current = null;
    _notifyEnded(sessionId);
    _invalidations.add(SessionInvalidation(message, signedOut: signedOut));
    await _storage.delete(key: _key);
    await _storage.delete(key: _learningKey);
    await _storage.delete(key: _assessmentKey);
  });

  Future<Map<String, dynamic>> _readAttempts(String sessionId) async {
    try {
      final raw = await _storage.read(key: _assessmentKey);
      if (raw == null) return {};
      final envelope = jsonDecode(raw) as Map;
      return envelope['sessionId'] == sessionId
          ? Map<String, dynamic>.from(envelope['attempts'] as Map)
          : {};
    } on Object {
      return {};
    }
  }

  Future<String?> lastQuizAttempt(String sessionId, String quizId) =>
      _serialize(() async {
        if (_current?.sessionId != sessionId) return null;
        return (await _readAttempts(sessionId))[quizId] as String?;
      });

  Future<void> rememberQuizAttempt(
    String sessionId,
    String quizId,
    String attemptId,
  ) => _serialize(() async {
    if (_current?.sessionId != sessionId) return;
    final attempts = await _readAttempts(sessionId);
    attempts.remove(quizId);
    attempts[quizId] = attemptId;
    while (attempts.length > 100) {
      attempts.remove(attempts.keys.first);
    }
    await _storage.write(
      key: _assessmentKey,
      value: jsonEncode({'sessionId': sessionId, 'attempts': attempts}),
    );
  });

  Future<Map<String, dynamic>?> readLearningData(String sessionId) =>
      _serialize(() async {
        if (_current?.sessionId != sessionId) return null;
        final raw = await _storage.read(key: _learningKey);
        if (raw == null) return {};
        try {
          final envelope = Map<String, dynamic>.from(jsonDecode(raw) as Map);
          return envelope['sessionId'] == sessionId
              ? Map<String, dynamic>.from(envelope['data'] as Map)
              : {};
        } on Object {
          await _storage.delete(key: _learningKey);
          return {};
        }
      });

  Future<bool> writeLearningData(String sessionId, Map<String, dynamic> data) =>
      _serialize(() async {
        if (_current?.sessionId != sessionId) return false;
        await _storage.write(
          key: _learningKey,
          value: jsonEncode({'sessionId': sessionId, 'data': data}),
        );
        return true;
      });
}
