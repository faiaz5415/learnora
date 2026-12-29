import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../repository/auth_repository.dart';
import '../data/session_store.dart';
import '../model/auth_failure.dart';
import '../model/session_verification.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthState()) {
    on<AuthEvent>(_handle, transformer: sequential());
    _subscription = _repository.invalidations.listen(
      (event) => add(
        AuthSessionInvalidated(event.message, signedOut: event.signedOut),
      ),
    );
  }
  final AuthRepository _repository;
  late final StreamSubscription<SessionInvalidation> _subscription;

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
              message: ApiFeedback.message(error),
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
      case AuthLoginRequested() || AuthRegistrationRequested():
        if (state.status == AuthStatus.authenticated) return;
        final reauth = state.requiresReauthentication;
        final form = event is AuthRegistrationRequested
            ? AuthForm.registration
            : AuthForm.login;
        emit(
          AuthState(
            status: AuthStatus.loading,
            form: form,
            requiresReauthentication: reauth,
          ),
        );
        try {
          final session = switch (event) {
            AuthLoginRequested(:final email, :final password) =>
              await _repository.login(email, password),
            AuthRegistrationRequested(
              :final name,
              :final email,
              :final password,
            ) =>
              await _repository.register(name, email, password),
            _ => throw StateError('Unsupported authentication event'),
          };
          emit(
            AuthState(
              status: AuthStatus.authenticated,
              user: session.user,
              notice: event is AuthRegistrationRequested
                  ? 'Your student account has been created.'
                  : 'Signed in successfully.',
            ),
          );
        } on ApiException catch (error) {
          emit(
            AuthState(
              status: AuthStatus.unauthenticated,
              message: ApiFeedback.message(error),
              failure: AuthFailureKind.fromException(error),
              form: form,
              requiresReauthentication: reauth,
            ),
          );
        } on Object {
          emit(
            AuthState(
              status: AuthStatus.unauthenticated,
              message: 'Unable to complete the request. Please try again.',
              form: form,
              requiresReauthentication: reauth,
            ),
          );
        }
      case AuthFormFeedbackCleared():
        if (state.status == AuthStatus.unauthenticated && state.form != null) {
          emit(
            AuthState(
              status: AuthStatus.unauthenticated,
              requiresReauthentication: state.requiresReauthentication,
            ),
          );
        }
      case AuthProfileUpdated():
        final user = _repository.currentSession?.user;
        if (state.status != AuthStatus.authenticated ||
            user == null ||
            user.id != state.user?.id) {
          return;
        }
        emit(AuthState(status: AuthStatus.authenticated, user: user));
      case AuthLogoutRequested():
        emit(const AuthState(status: AuthStatus.restoring));
        try {
          await _repository.logout();
          emit(
            const AuthState(
              status: AuthStatus.unauthenticated,
              notice: 'Signed out successfully.',
            ),
          );
        } on ApiException catch (error) {
          emit(
            AuthState(
              status: AuthStatus.unauthenticated,
              message:
                  'Signed out on this device, but server sign-out could not be confirmed. ${ApiFeedback.message(error)}',
              failure: AuthFailureKind.unknown,
            ),
          );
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
        if (_repository.currentSession != null ||
            state.status == AuthStatus.unauthenticated) {
          return;
        }
        emit(
          AuthState(
            status: AuthStatus.unauthenticated,
            message: event.signedOut ? null : event.message,
            notice: event.signedOut ? event.message : null,
            requiresReauthentication: !event.signedOut,
          ),
        );
    }
  }
}
