import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'help_screen.dart';
import 'settings_screen.dart';

class AccountAction {
  const AccountAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;
}

class AccountMoreScreen extends StatelessWidget {
  const AccountMoreScreen({
    super.key,
    required this.user,
    this.extraActions = const [],
  });
  final AuthUser user;
  final List<AccountAction> extraActions;

  void _signOut(BuildContext context) {
    final bloc = context.read<AuthBloc>();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again to access your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              bloc.add(const AuthLogoutRequested());
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => WorkspacePage(
    children: [
      const WorkspaceHeader(title: 'More'),
      const SizedBox(height: AppSizes.lg),
      AppCard(
        child: Row(
          children: [
            UserAvatar(user: user, radius: 30),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name, style: TextFontStyle.cardTitle),
                  const SizedBox(height: AppSizes.xs),
                  Text(user.email, style: TextFontStyle.caption),
                  const SizedBox(height: AppSizes.sm),
                  StatusChip(
                    label: RoleNavigationConfig.label(user.role),
                    icon: Icons.shield_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSizes.lg),
      for (final action in [
        AccountAction(
          title: 'Profile',
          subtitle: 'Account information',
          icon: Icons.person_outline,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => ProfileScreen(user: user)),
          ),
        ),
        ...extraActions,
        AccountAction(
          title: 'Notifications',
          subtitle: 'Updates and activity',
          icon: Icons.notifications_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => NotificationsScreen(role: user.role),
            ),
          ),
        ),
        AccountAction(
          title: 'Settings',
          subtitle: 'Preferences and account security',
          icon: Icons.settings_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => SettingsScreen(user: user)),
          ),
        ),
        AccountAction(
          title: 'Help and recovery',
          subtitle: 'Connection, account and learning help',
          icon: Icons.help_outline,
          onTap: () => Navigator.of(
            context,
          ).push<void>(MaterialPageRoute(builder: (_) => const HelpScreen())),
        ),
      ]) ...[
        AccountMenuTile(
          action: action,
          accent: RoleNavigationConfig.accent(user.role),
          soft: RoleNavigationConfig.softAccent(user.role),
        ),
        const SizedBox(height: AppSizes.sm),
      ],
      const SizedBox(height: AppSizes.lg),
      CustomButton(
        title: 'Sign out',
        variant: CustomButtonVariant.secondary,
        icon: Icons.logout,
        onPressed: () => _signOut(context),
      ),
    ],
  );
}

class AccountMenuTile extends StatelessWidget {
  const AccountMenuTile({
    super.key,
    required this.action,
    required this.accent,
    required this.soft,
  });
  final AccountAction action;
  final Color accent, soft;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: action.onTap,
    padding: const EdgeInsets.all(AppSizes.md),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(action.icon, color: accent, size: 21),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(action.title, style: TextFontStyle.bodyStrong),
              const SizedBox(height: 3),
              Text(action.subtitle, style: TextFontStyle.caption),
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right,
          size: 20,
          color: AppColors.textSecondary,
        ),
      ],
    ),
  );
}
