import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../model/management_sample.dart';
import 'managed_courses_screen.dart';

class UserDirectoryScreen extends StatelessWidget {
  const UserDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ManagementFilterCubit(),
    child: BlocBuilder<ManagementFilterCubit, String>(
      builder: (context, filter) {
        final users = ManagementSamples.users.where(
          (user) =>
              filter == 'All' ||
              (filter == 'Inactive' ? !user.active : user.role == filter),
        );
        return WorkspacePage(
          children: [
            const WorkspaceHeader(title: 'Users'),
            const SizedBox(height: AppSizes.md),
            const SampleDataLabel(),
            const SizedBox(height: AppSizes.lg),
            ManagementFilters(
              labels: const [
                'All',
                'Student',
                'Instructor',
                'Admin',
                'Inactive',
              ],
              selected: filter,
              onSelected: context.read<ManagementFilterCubit>().select,
            ),
            const SizedBox(height: AppSizes.md),
            for (final user in users) ...[
              AppCard(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => ManagementUserDetail(user: user),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.adminAccentSoft,
                      foregroundColor: AppColors.adminAccent,
                      child: Text(user.name.substring(0, 1)),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name, style: TextFontStyle.cardTitle),
                          const SizedBox(height: 3),
                          Text(user.email, style: TextFontStyle.caption),
                          const SizedBox(height: AppSizes.sm),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              StatusChip(label: user.role),
                              if (!user.active)
                                const StatusChip(
                                  label: 'Inactive',
                                  tone: StatusTone.warning,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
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

class ManagementUserDetail extends StatelessWidget {
  const ManagementUserDetail({super.key, required this.user});
  final ManagementUser user;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('User detail')),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.adminAccentSoft,
            foregroundColor: AppColors.adminAccent,
            child: Text(
              user.name.substring(0, 1),
              style: TextFontStyle.headline,
            ),
          ),
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          user.name,
          style: TextFontStyle.headline,
          textAlign: TextAlign.center,
        ),
        Text(
          user.email,
          style: TextFontStyle.caption,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSizes.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Account role', style: TextFontStyle.caption),
              Text(user.role, style: TextFontStyle.cardTitle),
              const Divider(height: 28),
              Text('Status', style: TextFontStyle.caption),
              StatusChip(
                label: user.active ? 'Active' : 'Inactive',
                tone: user.active ? StatusTone.success : StatusTone.warning,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        const StatusBanner(
          title: 'Account management',
          message:
              'User creation, role changes and account actions will be implemented in the admin UI and API phases.',
        ),
      ],
    ),
  );
}
