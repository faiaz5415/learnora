sealed class AuthEvent {
  const AuthEvent();
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthRecheckRequested extends AuthEvent {
  const AuthRecheckRequested();
}

final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});
  final String email, password;
}

final class AuthRegistrationRequested extends AuthEvent {
  const AuthRegistrationRequested({
    required this.name,
    required this.email,
    required this.password,
  });
  final String name, email, password;
}

/// Clear form-local feedback when the user leaves an authentication route.
final class AuthFormFeedbackCleared extends AuthEvent {
  const AuthFormFeedbackCleared();
}

final class AuthProfileUpdated extends AuthEvent {
  const AuthProfileUpdated();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthSessionInvalidated extends AuthEvent {
  const AuthSessionInvalidated(this.message, {this.signedOut = false});
  final String message;
  final bool signedOut;
}
