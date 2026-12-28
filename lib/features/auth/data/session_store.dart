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
  SessionStore(this._storage);

  final FlutterSecureStorage _storage;
  static const _key = 'learnora.auth.session.v1';
  AuthSession? _current;
  AuthSession? get current => _current;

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
      return null;
    }
  });

  Future<void> save(AuthSession session) => _serialize(() => _write(session));

  Future<void> _write(AuthSession session) async {
    await _storage.write(key: _key, value: jsonEncode(session.toJson()));
    _current = session;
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
    _current = null;
    await _storage.delete(key: _key);
  });

  Future<void> invalidateIfCurrent(
    String sessionId,
    String message, {
    bool signedOut = false,
  }) => _serialize(() async {
    if (_current?.sessionId != sessionId) return;
    _current = null;
    _invalidations.add(SessionInvalidation(message, signedOut: signedOut));
    await _storage.delete(key: _key);
  });
}
