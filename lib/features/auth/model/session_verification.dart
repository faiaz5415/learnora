import 'auth_session.dart';

enum SessionVerification { verified, cachedUnverified }

class AuthRestoreResult {
  const AuthRestoreResult(
    this.session, {
    this.verification = SessionVerification.verified,
  });
  final AuthSession? session;
  final SessionVerification verification;
}
