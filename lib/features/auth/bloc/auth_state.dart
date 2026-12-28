import 'package:equatable/equatable.dart';
import '../model/auth_session.dart';
import '../model/auth_failure.dart';
import '../model/session_verification.dart';

enum AuthStatus { initial, restoring, loading, unauthenticated, authenticated }

final class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.message,
    this.requiresReauthentication = false,
    this.failure,
    this.verification = SessionVerification.verified,
    this.isRechecking = false,
  });
  final AuthStatus status;
  final AuthUser? user;
  final String? message;
  final bool requiresReauthentication;
  final AuthFailureKind? failure;
  final SessionVerification verification;
  final bool isRechecking;
  @override
  List<Object?> get props => [
    status,
    user,
    message,
    requiresReauthentication,
    failure,
    verification,
    isRechecking,
  ];
}
