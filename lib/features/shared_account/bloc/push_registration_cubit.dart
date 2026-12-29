import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../auth/data/session_store.dart';
import '../repository/notification_repository.dart';

enum PushRegistrationPhase {
  unavailable,
  checking,
  permissionRequired,
  registered,
  failed,
}

typedef PushRegistrationState = ({
  PushRegistrationPhase phase,
  String? message,
});

/// Connects the current Android installation token to the active LMS session.
class PushRegistrationCubit extends Cubit<PushRegistrationState> {
  PushRegistrationCubit(this._repository, this._sessions)
    : super((phase: PushRegistrationPhase.unavailable, message: null));

  final NotificationRepository _repository;
  final SessionStore _sessions;
  final _deliveries = StreamController<bool>.broadcast();
  Stream<bool> get deliveries => _deliveries.stream;

  FirebaseMessaging? _messaging;
  String? _session, _registeredToken;
  bool _checking = false, _tokenChanged = false;
  DateTime? _retryAfter;
  CancelToken? _request;
  Future<void> _cleanup = Future<void>.value();
  Future<void> _tokenRead = Future<void>.value();
  StreamSubscription<String>? _tokens;
  StreamSubscription<RemoteMessage>? _foreground, _opened;

  bool _current(String id) =>
      !isClosed && _session == id && _sessions.current?.sessionId == id;

  void start(String id) {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _session == id) {
      return;
    }
    if (_session case final previous?) stopIfSession(previous);
    _session = id;
    unawaited(refresh());
  }

  Future<void> refresh({bool requestPermission = false}) async {
    final id = _session;
    if (id == null ||
        !_current(id) ||
        _checking ||
        (_retryAfter?.isAfter(DateTime.now()) ?? false)) {
      return;
    }
    _checking = true;
    emit((phase: PushRegistrationPhase.checking, message: null));
    try {
      await _cleanup;
      if (!_current(id)) return;
      if (_messaging == null) {
        final configured = await const MethodChannel(
          'learnora/push_config',
        ).invokeMethod<bool>('hasFirebaseConfig');
        if (!_current(id)) return;
        if (configured != true) {
          emit((
            phase: PushRegistrationPhase.unavailable,
            message:
                'Push notifications need a Firebase-enabled Android build.',
          ));
          return;
        }
        await Firebase.initializeApp();
        if (!_current(id)) return;
        _messaging = FirebaseMessaging.instance;
      }
      final messaging = _messaging!;
      final settings = requestPermission
          ? await messaging.requestPermission()
          : await messaging.getNotificationSettings();
      if (!_current(id)) return;
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        _registeredToken = null;
        emit((phase: PushRegistrationPhase.permissionRequired, message: null));
        return;
      }
      // The LMS contract requires registration tokens, not installation IDs.
      // ignore: deprecated_member_use
      _tokens ??= messaging.onTokenRefresh.listen(
        (_) {
          if (!_current(id)) return;
          if (_checking) {
            _tokenChanged = true;
          } else {
            unawaited(refresh());
          }
        },
        onError: (Object _) {
          if (_current(id) && !_checking) {
            emit((
              phase: PushRegistrationPhase.failed,
              message: 'Unable to refresh the device token. Try again.',
            ));
          }
        },
      );
      _foreground ??= FirebaseMessaging.onMessage.listen((_) {
        if (_current(id)) _deliveries.add(false);
      });
      if (_opened == null) {
        _opened = FirebaseMessaging.onMessageOpenedApp.listen((_) {
          if (_current(id)) _deliveries.add(true);
        });
        final initial = await messaging.getInitialMessage();
        if (initial != null && _current(id)) _deliveries.add(true);
      }
      if (!_current(id)) return;
      // ignore: deprecated_member_use
      final reading = messaging.getToken();
      _tokenRead = reading.then<void>(
        (_) {},
        onError: (Object _, StackTrace __) {},
      );
      final token = await reading;
      if (!_current(id)) return;
      if (token == null || token.isEmpty) {
        emit((
          phase: PushRegistrationPhase.failed,
          message: 'A device token is unavailable. Try again.',
        ));
        return;
      }
      if (_registeredToken != token) {
        final request = CancelToken();
        _request = request;
        await _repository.registerDevice(
          sessionId: id,
          token: token,
          platform: 'android',
          cancelToken: request,
        );
        if (!_current(id)) return;
        _registeredToken = token;
      }
      emit((phase: PushRegistrationPhase.registered, message: null));
    } on ApiException catch (error) {
      if (!_current(id)) return;
      if (error.statusCode == 429 || error.code == 'RATE_LIMITED') {
        _retryAfter = DateTime.now().add(
          Duration(seconds: error.retryAfterSeconds ?? 30),
        );
      }
      emit((
        phase: PushRegistrationPhase.failed,
        message: error.statusCode == 422
            ? _validationMessage(error)
            : ApiFeedback.message(error),
      ));
    } on Object {
      if (_current(id)) {
        emit((
          phase: PushRegistrationPhase.failed,
          message: 'Unable to connect to push notifications. Try again.',
        ));
      }
    } finally {
      if (_current(id)) {
        _checking = false;
        _request = null;
        if (_tokenChanged) {
          _tokenChanged = false;
          unawaited(refresh());
        }
      }
    }
  }

  String _validationMessage(ApiException error) {
    final fields = error.fieldErrors.keys
        .where((field) => field == 'token' || field == 'platform')
        .toList();
    if (fields.isEmpty) return 'The server rejected this device registration.';
    return 'Device registration fields rejected: ${fields.join(', ')}.';
  }

  void stopIfSession(String id) {
    if (_session != id) return;
    _session = _registeredToken = null;
    _checking = _tokenChanged = false;
    _retryAfter = null;
    _request?.cancel();
    _request = null;
    unawaited(_tokens?.cancel());
    unawaited(_foreground?.cancel());
    unawaited(_opened?.cancel());
    _tokens = _foreground = _opened = null;
    if (_messaging case final messaging?) {
      final pendingToken = _tokenRead;
      _cleanup = _cleanup.then((_) async {
        await pendingToken;
        try {
          // ignore: deprecated_member_use
          await messaging.deleteToken();
        } on Object {
          // LMS logout revokes the server registration independently.
        }
      });
    }
    if (!isClosed) {
      emit((phase: PushRegistrationPhase.unavailable, message: null));
    }
  }

  @override
  Future<void> close() async {
    if (_session case final id?) stopIfSession(id);
    await _cleanup;
    await _deliveries.close();
    await super.close();
  }
}
