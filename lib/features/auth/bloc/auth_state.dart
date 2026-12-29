import 'package:equatable/equatable.dart';
import '../model/auth_session.dart';
import '../model/auth_failure.dart';
import '../model/session_verification.dart';

enum AuthStatus { initial, restoring, loading, unauthenticated, authenticated }

/// Session messages are unscoped; form failures belong to one auth route.
enum AuthForm { login, registration }

final class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.message,
    this.notice,
    this.requiresReauthentication = false,
    this.failure,
    this.form,
    this.verification = SessionVerification.verified,
    this.isRechecking = false,
  });
  final AuthStatus status;
  final AuthUser? user;
  final String? message;
  final String? notice;
  final bool requiresReauthentication;
  final AuthFailureKind? failure;
  final AuthForm? form;
  final SessionVerification verification;
  final bool isRechecking;
  @override
  List<Object?> get props => [
    status,
    user,
    message,
    notice,
    requiresReauthentication,
    failure,
    form,
    verification,
    isRechecking,
  ];
}
