import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../management/bloc/management_cubits.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import 'live_admin_user_detail_screen.dart';
import 'live_admin_user_editor_screen.dart';

Future<void> refreshAdminUsers(BuildContext context) async {
  await Future.wait([
    context.read<ManagementListCubit<AuthUser>>().refresh(),
    context.read<ManagementDashboardCubit>().refresh(),
  ]);
}

Future<void> openAdminUserCreator(BuildContext context, AuthUser actor) async {
  final created = await Navigator.of(context).push<AuthUser>(
    MaterialPageRoute(builder: (_) => LiveAdminUserEditorScreen(actor: actor)),
  );
  if (created != null && context.mounted) await refreshAdminUsers(context);
}

class LiveAdminUserDirectoryScreen extends StatelessWidget {
  const LiveAdminUserDirectoryScreen({super.key, required this.actor});
  final AuthUser actor;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ManagementListCubit<AuthUser>, ManagementListState<AuthUser>>(
        builder: (context, state) {
          final cubit = context.read<ManagementListCubit<AuthUser>>();
          return WorkspacePage(
            onRefresh: cubit.refresh,
            children: [
              const WorkspaceHeader(
                title: 'Users',
                subtitle: 'Account management',
              ),
              const SizedBox(height: AppSizes.md),
              CustomTextField(
                label: 'Search users',
                hint: 'Name or email',
                prefixIcon: const Icon(Icons.search),
                textInputAction: TextInputAction.search,
                onFieldSubmitted: cubit.search,
                onChanged: (value) {
                  if (value.isEmpty) {
                    cubit.search('');
                  }
                },
              ),
              const SizedBox(height: AppSizes.md),
              Wrap(
                spacing: AppSizes.sm,
                children: [
                  for (final role in <AppRole?>[null, ...AppRole.values])
                    ChoiceChip(
                      label: Text(
                        role == null
                            ? 'All roles'
                            : RoleNavigationConfig.label(role),
                      ),
                      selected: state.filter == (role?.name ?? ''),
                      onSelected: (_) => cubit.filter(role?.name ?? ''),
                      showCheckmark: false,
                    ),
                ],
              ),
              const SizedBox(height: AppSizes.md),
              CustomButton(
                title: 'Create user',
                icon: Icons.person_add_outlined,
                onPressed: () => openAdminUserCreator(context, actor),
              ),
              const SizedBox(height: AppSizes.md),
              if (state.error != null)
                StatusBanner(
                  title: state.error!,
                  tone: StatusTone.error,
                  actionLabel: 'Retry',
                  onAction: cubit.refresh,
                ),
              if (state.busy && state.items.isEmpty)
                const SkeletonCard(semanticLabel: 'Loading users'),
              if (!state.busy && state.items.isEmpty && state.error == null)
                const StateView(
                  title: 'No users found',
                  message: 'Try a different name, email or role.',
                  icon: Icons.people_outline,
                ),
              for (final user in state.items) ...[
                AppCard(
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => LiveAdminUserDetailScreen(
                          actor: actor,
                          id: user.id,
                        ),
                      ),
                    );
                    if (context.mounted) await refreshAdminUsers(context);
                  },
                  child: Row(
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
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.md),
              ],
              if (state.hasNext)
                CustomButton(
                  title: 'Load more',
                  variant: CustomButtonVariant.secondary,
                  isLoading: state.busy,
                  onPressed: state.busy ? null : cubit.more,
                ),
            ],
          );
        },
      );
}
