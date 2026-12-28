import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';
import '../model/admin_models.dart';
import 'admin_user_editor_screen.dart';
import 'widgets/admin_action_tile.dart';
import 'widgets/admin_confirmation_dialog.dart';
import 'widgets/admin_page.dart';

class AdminUserDetailScreen extends StatelessWidget {
  const AdminUserDetailScreen({
    super.key,
    required this.actor,
    required this.target,
  });
  final AuthUser actor, target;
  @override
  Widget build(BuildContext context) {
    final allowed = AdminActionPolicy.canManage(actor, target);
    final self =
        actor.id == target.id ||
        actor.email.trim().toLowerCase() == target.email.trim().toLowerCase();
    void editor(AdminUserEditorMode mode) => Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            AdminUserEditorScreen(actor: actor, mode: mode, target: target),
      ),
    );
    return AdminPage(
      title: 'User detail',
      sample: !self,
      children: [
        Center(
          child: CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.adminAccentSoft,
            child: Text(
              target.name.isEmpty ? '?' : target.name[0].toUpperCase(),
              style: TextFontStyle.display.copyWith(
                color: AppColors.adminAccent,
              ),
            ),
          ),
        ),
        Text(
          target.name,
          textAlign: TextAlign.center,
          style: TextFontStyle.headline,
        ),
        Text(
          target.email,
          textAlign: TextAlign.center,
          style: TextFontStyle.caption,
        ),
        Center(
          child: Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              StatusChip(
                label: RoleNavigationConfig.label(target.role),
                icon: Icons.shield_outlined,
              ),
              StatusChip(
                label: target.isActive ? 'Active' : 'Inactive',
                tone: target.isActive ? StatusTone.success : StatusTone.warning,
              ),
              if (self) const StatusChip(label: 'Your account'),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Account information', style: TextFontStyle.sectionTitle),
              const SizedBox(height: AppSizes.md),
              Text('Role', style: TextFontStyle.caption),
              Text(
                RoleNavigationConfig.label(target.role),
                style: TextFontStyle.bodyStrong,
              ),
              const Divider(height: 24),
              Text('Account status', style: TextFontStyle.caption),
              Text(
                target.isActive ? 'Active' : 'Inactive',
                style: TextFontStyle.bodyStrong,
              ),
            ],
          ),
        ),
        if (allowed) ...[
          Text('Management actions', style: TextFontStyle.sectionTitle),
          AdminActionTile(
            title: 'Edit name',
            subtitle: 'Update display name',
            icon: Icons.edit_outlined,
            onTap: () => editor(AdminUserEditorMode.name),
          ),
          AdminActionTile(
            title: 'Change role',
            subtitle: 'Review permissions before changing role',
            icon: Icons.admin_panel_settings_outlined,
            onTap: () => editor(AdminUserEditorMode.role),
          ),
          AdminActionTile(
            title: target.isActive
                ? 'Deactivate account'
                : 'Reactivate account',
            subtitle: target.isActive
                ? 'Review disabling access'
                : 'Review restoring access',
            icon: target.isActive ? Icons.block : Icons.check_circle_outline,
            danger: target.isActive,
            onTap: () => reviewAdminAction(
              context,
              title: target.isActive
                  ? 'Review deactivation'
                  : 'Review reactivation',
              message: target.isActive
                  ? 'Deactivate ${target.name} (${target.email})? This would block account access. The server must decide the final outcome.'
                  : 'Reactivate ${target.name} (${target.email})? Server confirmation is required.',
            ),
          ),
          AdminActionTile(
            title: 'Delete user',
            subtitle: 'Permanent operation; confirmation required',
            icon: Icons.delete_outline,
            danger: true,
            onTap: () => reviewAdminAction(
              context,
              title: 'Review user deletion',
              message:
                  'Delete ${target.name} (${target.email})? A real deletion may be irreversible. Check server restrictions and dependencies first.',
              destructive: true,
              confirmText: 'DELETE',
            ),
          ),
        ] else
          StatusBanner(
            title: self
                ? 'Your own account is protected'
                : 'Management action unavailable',
            message: self
                ? 'Administrative role, status and deletion actions are not available for your own account. Edit your personal details from Profile.'
                : 'Only an active administrator may manage other accounts.',
            tone: StatusTone.warning,
          ),
        if (allowed)
          const StatusBanner(
            title: 'Account changes not connected',
            message:
                'All actions are review-only. Actual account permissions and status are unchanged.',
          ),
      ],
    );
  }
}
