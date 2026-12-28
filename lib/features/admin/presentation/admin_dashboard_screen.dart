import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/section_header.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../management/model/management_sample.dart';
import '../../management/presentation/managed_courses_screen.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/metric_card.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../../shared_account/presentation/notifications_screen.dart';
import '../data/admin_ui_samples.dart';
import 'admin_user_editor_screen.dart';
import 'widgets/admin_action_tile.dart';
import 'widgets/admin_trend_card.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    const stats = AdminUiSamples.dashboard;
    final topCourses = ManagementSamples.allCourses.toList()
      ..sort((a, b) => b.learners.compareTo(a.learners));
    final metrics = [
      ('${stats.students}', 'Students', Icons.people_outline),
      ('${stats.courses}', 'Courses', Icons.menu_book_outlined),
      ('${stats.enrollments}', 'Enrollments', Icons.school_outlined),
      ('BDT ${stats.revenue}', 'Revenue', Icons.payments_outlined),
    ];
    return WorkspacePage(
      children: [
        WorkspaceHeader(
          title: user.name,
          user: user,
          subtitle: 'Platform overview,',
          onNotifications: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => const NotificationsScreen(role: AppRole.admin),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.md),
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.sectionGap),
        const SectionHeader(title: 'Operations overview'),
        const SizedBox(height: AppSizes.md),
        for (var i = 0; i < metrics.length; i += 2) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MetricCard(
                  value: metrics[i].$1,
                  label: metrics[i].$2,
                  icon: metrics[i].$3,
                  accent: AppColors.adminAccent,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: MetricCard(
                  value: metrics[i + 1].$1,
                  label: metrics[i + 1].$2,
                  icon: metrics[i + 1].$3,
                  accent: AppColors.adminAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Course completion', style: TextFontStyle.cardTitle),
              const SizedBox(height: AppSizes.md),
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: stats.completionPercent / 100,
                      color: AppColors.adminAccent,
                      backgroundColor: AppColors.adminAccentSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Text(
                    '${stats.completionPercent.round()}%',
                    style: TextFontStyle.bodyStrong,
                  ),
                ],
              ),
              const Divider(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${stats.publishedCourses} published courses',
                      style: TextFontStyle.caption,
                    ),
                  ),
                  const Icon(
                    Icons.star_rounded,
                    color: AppColors.warning,
                    size: 18,
                  ),
                  const SizedBox(width: AppSizes.xs),
                  Text(
                    '${stats.averageRating} avg.',
                    style: TextFontStyle.bodyStrong,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.sectionGap),
        const SectionHeader(title: 'Enrollment & revenue'),
        const SizedBox(height: AppSizes.md),
        AdminTrendCard(daily: stats.daily),
        const SizedBox(height: AppSizes.sectionGap),
        const SectionHeader(title: 'Needs attention'),
        const SizedBox(height: AppSizes.md),
        AdminActionTile(
          title: 'Submissions to grade',
          subtitle: '${stats.submissionsToGrade} across all courses',
          icon: Icons.assignment_late_outlined,
        ),
        const SizedBox(height: AppSizes.md),
        AdminActionTile(
          title: 'Unpublished courses',
          subtitle:
              '${stats.courses - stats.publishedCourses} draft or archived courses',
          icon: Icons.layers_outlined,
          onTap: () =>
              context.read<RoleNavigationCubit>().open(RoleDestination.courses),
        ),
        const SizedBox(height: AppSizes.md),
        AdminActionTile(
          title: 'Create user',
          subtitle: 'Prepare a new account',
          icon: Icons.person_add_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => AdminUserEditorScreen(
                actor: user,
                mode: AdminUserEditorMode.create,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.sectionGap),
        SectionHeader(
          title: 'Top courses',
          actionLabel: 'View all',
          onAction: () =>
              context.read<RoleNavigationCubit>().open(RoleDestination.courses),
        ),
        for (final course in topCourses.take(3)) ...[
          const SizedBox(height: AppSizes.md),
          ManagedCourseCard(course: course, admin: true),
        ],
      ],
    );
  }
}
