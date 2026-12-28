import 'package:equatable/equatable.dart';
import '../model/auth_session.dart';

enum AuthStatus { initial, restoring, loading, unauthenticated, authenticated }

final class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.message,
    this.requiresReauthentication = false,
  });
  final AuthStatus status;
  final AuthUser? user;
  final String? message;
  final bool requiresReauthentication;
  @override
  List<Object?> get props => [status, user, message, requiresReauthentication];
}
