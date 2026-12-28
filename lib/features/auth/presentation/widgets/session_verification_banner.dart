import 'package:flutter/material.dart';
import '../../../../common_widgets/reliability_banner.dart';

class SessionVerificationBanner extends StatelessWidget {
  const SessionVerificationBanner({
    super.key,
    required this.checking,
    required this.onRetry,
  });
  final bool checking;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => ReliabilityBanner(
    state: checking
        ? ReliabilityState.sessionChecking
        : ReliabilityState.sessionUnverified,
    message: checking
        ? 'Checking access with Learnora.'
        : 'Using cached sign-in. Online access and current permissions have not been confirmed.',
    actionLabel: checking ? null : 'Check again',
    onAction: checking ? null : onRetry,
    announce: true,
  );
}
