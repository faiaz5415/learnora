import 'package:flutter/material.dart';
import '../../../../common_widgets/status_banner.dart';
import '../../model/auth_failure.dart';

class AuthFailureBanner extends StatelessWidget {
  const AuthFailureBanner({super.key, required this.message, this.failure});
  final String message;
  final AuthFailureKind? failure;
  @override
  Widget build(BuildContext context) {
    final (title, detail, tone, icon) = switch (failure) {
      AuthFailureKind.connection => (
        'Connection unavailable',
        'Check your internet connection and try signing in again.',
        StatusTone.warning,
        Icons.wifi_off,
      ),
      AuthFailureKind.timeout => (
        'Connection is slow',
        'The request timed out. Try signing in again when the connection improves.',
        StatusTone.warning,
        Icons.schedule,
      ),
      AuthFailureKind.rateLimited => (
        'Too many attempts',
        'Wait before trying again. Do not repeatedly submit your credentials.',
        StatusTone.warning,
        Icons.schedule,
      ),
      AuthFailureKind.server => (
        'Service temporarily unavailable',
        'Try again in a moment.',
        StatusTone.error,
        Icons.error_outline,
      ),
      AuthFailureKind.permission => (
        'Account access unavailable',
        message,
        StatusTone.error,
        Icons.lock_outline,
      ),
      _ => (message, null, StatusTone.error, Icons.error_outline),
    };
    return Semantics(
      liveRegion: true,
      child: StatusBanner(
        title: title,
        message: detail,
        tone: tone,
        icon: icon,
      ),
    );
  }
}
