import 'package:flutter/material.dart';

import '../../../../common_widgets/status_banner.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../networks/exception_handler/api_exception.dart';
import '../../../../networks/exception_handler/api_feedback.dart';

class AccountActionError extends StatelessWidget {
  const AccountActionError({super.key, required this.error});
  final ApiException? error;

  @override
  Widget build(BuildContext context) {
    final failure = error;
    if (failure == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.md),
      child: Semantics(
        liveRegion: true,
        child: StatusBanner(
          title: ApiFeedback.message(failure),
          tone:
              failure.code == 'RATE_LIMITED' ||
                  failure.statusCode == 429 ||
                  failure.code == 'FEATURE_NOT_CONFIGURED' ||
                  failure.code == 'NETWORK_ERROR' ||
                  failure.code == 'TIMEOUT'
              ? StatusTone.warning
              : StatusTone.error,
        ),
      ),
    );
  }
}
