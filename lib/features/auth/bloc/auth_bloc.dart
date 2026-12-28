import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../repository/auth_repository.dart';
import '../model/auth_failure.dart';
import '../model/session_verification.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthState()) {
    on<AuthEvent>(_handle, transformer: sequential());
    _subscription = _repository.invalidations.listen(
      (message) => add(AuthSessionInvalidated(message)),
    );
  }
  final AuthRepository _repository;
  late final StreamSubscription<String> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }

  Future<void> _handle(AuthEvent event, Emitter<AuthState> emit) async {
    switch (event) {
      case AuthStarted():
        emit(const AuthState(status: AuthStatus.restoring));
        try {
          final result = await _repository.restoreWithVerification();
          final user = result.session?.user;
          emit(
            AuthState(
              status: user != null && user.isActive
                  ? AuthStatus.authenticated
                  : AuthStatus.unauthenticated,
              user: user != null && user.isActive ? user : null,
              verification: result.verification,
            ),
          );
        } on ApiException catch (error) {
          emit(
            AuthState(
              status: AuthStatus.unauthenticated,
              message: error.message,
              failure: AuthFailureKind.fromException(error),
            ),
          );
        } on Object {
          emit(
            const AuthState(
              status: AuthStatus.unauthenticated,
              message: 'Could not restore your session. Please sign in.',
            ),
          );
        }
      case AuthRecheckRequested():
        final previous = state;
        if (previous.status != AuthStatus.authenticated ||
            previous.verification != SessionVerification.cachedUnverified ||
            previous.user == null) {
          return;
        }
        emit(
          AuthState(
            status: AuthStatus.authenticated,
            user: previous.user,
            verification: previous.verification,
            isRechecking: true,
          ),
        );
        try {
          final result = await _repository.restoreWithVerification();
          final user = result.session?.user;
          if (user == null || !user.isActive) {
            emit(
              const AuthState(
                status: AuthStatus.unauthenticated,
                requiresReauthentication: true,
                message: 'Please sign in again.',
              ),
            );
          } else {
            emit(
              AuthState(
                status: AuthStatus.authenticated,
                user: user,
                verification: result.verification,
              ),
            );
          }
        } on ApiException catch (error) {
          if (_repository.currentSession == null) {
            emit(
              const AuthState(
                status: AuthStatus.unauthenticated,
                requiresReauthentication: true,
                message: 'Please sign in again.',
              ),
            );
          } else {
            emit(
              AuthState(
                status: AuthStatus.authenticated,
                user: previous.user,
                verification: SessionVerification.cachedUnverified,
                failure: AuthFailureKind.fromException(error),
              ),
            );
          }
        } on Object {
          if (_repository.currentSession == null) {
            emit(
              const AuthState(
                status: AuthStatus.unauthenticated,
                requiresReauthentication: true,
              ),
            );
          } else {
            emit(
              AuthState(
                status: AuthStatus.authenticated,
                user: previous.user,
                verification: SessionVerification.cachedUnverified,
                failure: AuthFailureKind.unknown,
              ),
            );
          }
        }
      case AuthLoginRequested():
        if (state.status == AuthStatus.authenticated) return;
        final reauth = state.requiresReauthentication;
        emit(
          AuthState(
            status: AuthStatus.loading,
            requiresReauthentication: reauth,
          ),
        );
        try {
          final session = await _repository.login(event.email, event.password);
          emit(AuthState(status: AuthStatus.authenticated, user: session.user));
        } on ApiException catch (error) {
          emit(
            AuthState(
              status: AuthStatus.unauthenticated,
              message: error.message,
              failure: AuthFailureKind.fromException(error),
              requiresReauthentication: reauth,
            ),
          );
        } on Object {
          emit(
            AuthState(
              status: AuthStatus.unauthenticated,
              message: 'Unable to sign in. Please try again.',
              requiresReauthentication: reauth,
            ),
          );
        }
      case AuthLogoutRequested():
        emit(const AuthState(status: AuthStatus.restoring));
        try {
          await _repository.logout();
          emit(const AuthState(status: AuthStatus.unauthenticated));
        } on Object {
          emit(
            const AuthState(
              status: AuthStatus.unauthenticated,
              message:
                  'Sign-out could not be fully confirmed. Please try again online.',
            ),
          );
        }
      case AuthSessionInvalidated():
        if (_repository.currentSession != null) return;
        emit(
          AuthState(
            status: AuthStatus.unauthenticated,
            message: event.message,
            requiresReauthentication: true,
          ),
        );
    }
  }
}
