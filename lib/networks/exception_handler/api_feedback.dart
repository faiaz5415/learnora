import 'api_exception.dart';

/// A single response-to-user-message policy for every feature.
/// Keep server field errors, but do not infer which credential was incorrect.
abstract final class ApiFeedback {
  static String message(ApiException error) {
    if (error.code == 'INVALID_CREDENTIALS') {
      return 'Email or password is incorrect';
    }
    if (error.code == 'RATE_LIMITED' || error.statusCode == 429) {
      final seconds = error.retryAfterSeconds;
      return seconds == null || seconds == 0
          ? 'Too many requests. Please wait before trying again.'
          : 'Too many requests. Please try again in $seconds seconds.';
    }
    if (error.code == 'PAYMENT_GATEWAY_ERROR') {
      return 'The payment gateway is unavailable. Check payment history before trying again.';
    }
    if (error.code == 'COURSE_NOT_COMPLETED') {
      return 'Complete every lesson before claiming this certificate.';
    }
    if (error.code == 'FEATURE_NOT_CONFIGURED') {
      return 'This service is not configured on the server. Please contact support.';
    }
    if (error.code == 'INVALID_RESPONSE') {
      return 'The server returned an unexpected response. Please try again.';
    }
    if (error.code == 'NETWORK_ERROR' || error.code == 'TIMEOUT') {
      return error.message;
    }
    if ((error.statusCode ?? 0) >= 500) {
      return 'The service is temporarily unavailable. Please try again later.';
    }
    final fields = error.fieldErrors;
    final message = error.message.trim().isEmpty
        ? 'Something went wrong. Please try again.'
        : error.message.trim();
    // Action-specific API errors already carry their complete user message.
    // In particular CODE_INVALID can repeat the same text in details[].
    if (error.code != 'VALIDATION_ERROR' || fields.isEmpty) return message;

    final lines = fields.entries
        .where((entry) => entry.value.trim().isNotEmpty)
        .map((entry) => '${entry.key}: ${entry.value.trim()}')
        .toList();
    return lines.isEmpty ? message : lines.join('\n');
  }
}
