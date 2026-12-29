import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';
import '../bloc/admin_user_cubit.dart';
import '../model/admin_models.dart';
import 'live_admin_user_editor_screen.dart';
import 'widgets/admin_action_tile.dart';
import 'widgets/admin_page.dart';

class LiveAdminUserDetailScreen extends StatelessWidget {
  const LiveAdminUserDetailScreen({
    super.key,
    required this.actor,
    required this.id,
  });
  final AuthUser actor;
  final String id;

  Future<void> _edit(BuildContext context, AuthUser target) async {
    final cubit = context.read<AdminUserCubit>();
    final updated = await Navigator.of(context).push<AuthUser>(
      MaterialPageRoute(
        builder: (_) => LiveAdminUserEditorScreen(actor: actor, target: target),
      ),
    );
    if (updated != null && context.mounted) await cubit.load(id);
  }

  Future<void> _confirm(
    BuildContext context,
    AuthUser user, {
    bool delete = false,
  }) async {
    final cubit = context.read<AdminUserCubit>();
    final action = delete
        ? 'Delete user'
        : user.isActive
        ? 'Deactivate account'
        : 'Reactivate account';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$action?'),
        content: Text(
          delete
              ? 'Permanently delete ${user.name} (${user.email})? This cannot be undone.'
              : user.isActive
              ? 'Deactivate ${user.email}? All their sessions will be signed out.'
              : 'Restore access for ${user.email}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: delete || user.isActive
                ? FilledButton.styleFrom(backgroundColor: AppColors.error)
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (delete) {
      await cubit.delete(user);
    } else {
      await cubit.toggle(user);
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AdminUserCubit(locator(), actor)..load(id),
    child: BlocConsumer<AdminUserCubit, AdminUserState>(
      listener: (context, state) {
        if (state.deleted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('User deleted.')));
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final user = state.user;
        final allowed =
            user != null &&
            state.verified &&
            !state.busy &&
            AdminActionPolicy.canManage(actor, user);
        return PopScope(
          canPop: !state.busy,
          child: AdminPage(
            title: 'User detail',
            sample: false,
            children: [
              if (state.error != null)
                StatusBanner(
                  title: state.error!,
                  tone: StatusTone.error,
                  actionLabel: 'Reload',
                  onAction: () => context.read<AdminUserCubit>().load(id),
                ),
              if (state.busy) const SkeletonCard(semanticLabel: 'Loading user'),
              if (user != null) ...[
                Center(
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: AppColors.adminAccentSoft,
                    foregroundColor: AppColors.adminAccent,
                    child: Text(
                      user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                      style: TextFontStyle.display,
                    ),
                  ),
                ),
                Text(
                  user.name,
                  textAlign: TextAlign.center,
                  style: TextFontStyle.headline,
                ),
                Text(
                  user.email,
                  textAlign: TextAlign.center,
                  style: TextFontStyle.caption,
                ),
                Center(
                  child: Wrap(
                    spacing: AppSizes.sm,
                    runSpacing: AppSizes.sm,
                    children: [
                      StatusChip(label: RoleNavigationConfig.label(user.role)),
                      StatusChip(
                        label: user.isActive ? 'Active' : 'Inactive',
                        tone: user.isActive
                            ? StatusTone.success
                            : StatusTone.warning,
                      ),
                      if (user.id == actor.id)
                        const StatusChip(label: 'Your account'),
                    ],
                  ),
                ),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Account information',
                        style: TextFontStyle.sectionTitle,
                      ),
                      const SizedBox(height: AppSizes.md),
                      Text('Role: ${RoleNavigationConfig.label(user.role)}'),
                      const Divider(),
                      Text('Status: ${user.isActive ? 'Active' : 'Inactive'}'),
                    ],
                  ),
                ),
                if (AdminActionPolicy.canManage(actor, user)) ...[
                  Text('Management actions', style: TextFontStyle.sectionTitle),
                  AdminActionTile(
                    title: 'Edit name or role',
                    subtitle: 'Review access before saving',
                    icon: Icons.edit_outlined,
                    onTap: allowed ? () => _edit(context, user) : null,
                  ),
                  AdminActionTile(
                    title: user.isActive
                        ? 'Deactivate account'
                        : 'Reactivate account',
                    subtitle: user.isActive
                        ? 'Disable access and revoke sessions'
                        : 'Restore access',
                    icon: user.isActive
                        ? Icons.block
                        : Icons.check_circle_outline,
                    danger: user.isActive,
                    onTap: allowed ? () => _confirm(context, user) : null,
                  ),
                  AdminActionTile(
                    title: 'Delete user',
                    subtitle: 'Permanent operation; confirmation required',
                    icon: Icons.delete_outline,
                    danger: true,
                    onTap: allowed
                        ? () => _confirm(context, user, delete: true)
                        : null,
                  ),
                ] else
                  const StatusBanner(
                    title: 'Account protected',
                    message:
                        'Use Profile for personal changes. You cannot change your own access or delete your account here.',
                    tone: StatusTone.warning,
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
