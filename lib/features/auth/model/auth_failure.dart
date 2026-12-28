import '../../../networks/exception_handler/api_exception.dart';

enum AuthFailureKind {
  connection,
  timeout,
  server,
  featureUnavailable,
  rateLimited,
  permission,
  validation,
  unknown;

  static AuthFailureKind fromException(ApiException error) {
    if (error.code == 'NETWORK_ERROR') return connection;
    if (error.code == 'TIMEOUT') return timeout;
    if (error.code == 'FEATURE_NOT_CONFIGURED') return featureUnavailable;
    if (error.statusCode == 429 || error.code == 'RATE_LIMITED') {
      return rateLimited;
    }
    if ((error.statusCode ?? 0) >= 500) return server;
    if (error.statusCode == 403 || error.code == 'ACCOUNT_DISABLED') {
      return permission;
    }
    if (error.statusCode == 401 ||
        error.statusCode == 422 ||
        error.statusCode == 400) {
      return validation;
    }
    return unknown;
  }
}
