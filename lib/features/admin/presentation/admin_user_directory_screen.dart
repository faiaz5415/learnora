import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/admin_directory_cubit.dart';
import '../data/admin_ui_samples.dart';
import 'admin_user_detail_screen.dart';
import 'admin_user_editor_screen.dart';

class AdminUserDirectoryScreen extends StatelessWidget {
  const AdminUserDirectoryScreen({super.key, required this.actor});
  final AuthUser actor;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AdminDirectoryCubit(),
    child: BlocBuilder<AdminDirectoryCubit, AdminDirectoryState>(
      builder: (context, state) {
        final cubit = context.read<AdminDirectoryCubit>();
        final users = state.apply(AdminUiSamples.directory(actor));
        return WorkspacePage(
          children: [
            const WorkspaceHeader(
              title: 'Users',
              subtitle: 'Account management',
            ),
            const SizedBox(height: AppSizes.md),
            const SampleDataLabel(),
            const SizedBox(height: AppSizes.md),
            CustomTextField(
              label: 'Search users',
              hint: 'Name or email',
              prefixIcon: const Icon(Icons.search),
              onChanged: cubit.search,
            ),
            const SizedBox(height: AppSizes.md),
            Wrap(
              spacing: AppSizes.sm,
              runSpacing: AppSizes.xs,
              children: [
                for (final role in <AppRole?>[null, ...AppRole.values])
                  ChoiceChip(
                    label: Text(
                      role == null
                          ? 'All roles'
                          : RoleNavigationConfig.label(role),
                    ),
                    selected: state.role == role,
                    selectedColor: AppColors.adminAccentSoft,
                    showCheckmark: false,
                    onSelected: (_) => cubit.filterRole(role),
                  ),
              ],
            ),
            Wrap(
              spacing: AppSizes.sm,
              runSpacing: AppSizes.xs,
              children: [
                for (final active in <bool?>[null, true, false])
                  ChoiceChip(
                    label: Text(
                      active == null
                          ? 'All statuses'
                          : active
                          ? 'Active'
                          : 'Inactive',
                    ),
                    selected: state.active == active,
                    selectedColor: AppColors.adminAccentSoft,
                    showCheckmark: false,
                    onSelected: (_) => cubit.filterStatus(active),
                  ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            CustomButton(
              title: 'Create user',
              icon: Icons.person_add_outlined,
              onPressed: actor.role == AppRole.admin && actor.isActive
                  ? () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => AdminUserEditorScreen(
                          actor: actor,
                          mode: AdminUserEditorMode.create,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: AppSizes.md),
            Text(
              '${users.length} matching accounts | Sample directory',
              style: TextFontStyle.caption,
            ),
            const SizedBox(height: AppSizes.md),
            if (users.isEmpty)
              const StateView(
                title: 'No users match',
                message: 'Try a different name, email or filter.',
                icon: Icons.people_outline,
              ),
            for (final user in users) ...[
              AppCard(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        AdminUserDetailScreen(actor: actor, target: user),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.adminAccentSoft,
                      foregroundColor: AppColors.adminAccent,
                      child: Text(
                        user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                      ),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name, style: TextFontStyle.cardTitle),
                          Text(user.email, style: TextFontStyle.caption),
                          const SizedBox(height: AppSizes.sm),
                          Wrap(
                            spacing: AppSizes.sm,
                            runSpacing: AppSizes.xs,
                            children: [
                              StatusChip(
                                label: RoleNavigationConfig.label(user.role),
                              ),
                              StatusChip(
                                label: user.isActive ? 'Active' : 'Inactive',
                                tone: user.isActive
                                    ? StatusTone.success
                                    : StatusTone.warning,
                              ),
                              if (actor.id == user.id)
                                const StatusChip(label: 'You'),
                            ],
                          ),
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
              ),
              const SizedBox(height: AppSizes.md),
            ],
          ],
        );
      },
    ),
  );
}
