import 'package:flutter/material.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_scaffold.dart';

class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({
    super.key,
    required this.onHome,
    this.onSwitchAccount,
    this.roleLabel,
  });

  final VoidCallback onHome;
  final VoidCallback? onSwitchAccount;
  final String? roleLabel;

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Access',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthHeader(
          title: 'This area is not available for your account',
          subtitle: 'Your account does not have permission to open this area.',
          icon: Icons.shield_outlined,
          iconColor: AppColors.error,
          iconBackground: AppColors.errorSoft,
        ),
        const SizedBox(height: AppSizes.xxl),
        if (roleLabel != null) ...[
          StatusBanner(
            title: 'Signed in as $roleLabel',
            message: 'Account permissions are set by the server.',
            tone: StatusTone.info,
          ),
          const SizedBox(height: AppSizes.lg),
        ],
        CustomButton(title: 'Go to my home', onPressed: onHome),
        if (onSwitchAccount != null) ...[
          const SizedBox(height: AppSizes.md),
          CustomButton(
            title: 'Sign in with a different account',
            onPressed: onSwitchAccount,
            variant: CustomButtonVariant.secondary,
          ),
        ],
        const SizedBox(height: AppSizes.xl),
        const StatusBanner(
          title: 'Think this is a mistake?',
          message: 'Ask your course administrator to check your role.',
        ),
      ],
    ),
  );
}
