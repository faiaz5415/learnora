import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/section_header.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/metric_card.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../../shared_account/presentation/notifications_screen.dart';
import '../model/management_sample.dart';
import 'managed_courses_screen.dart';
import '../../instructor/presentation/widgets/instructor_action_tile.dart';
import '../../instructor/presentation/instructor_discussion_screen.dart';
import '../../instructor/presentation/learner_roster_screen.dart';

class ManagementDashboard extends StatelessWidget {
  const ManagementDashboard({super.key, required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final admin = user.role == AppRole.admin;
    final accent = RoleNavigationConfig.accent(user.role);
    final metrics = admin
        ? const [
            ('46', 'Courses', Icons.menu_book_outlined),
            ('8,412', 'Students', Icons.people_outline),
            ('12,930', 'Enrollments', Icons.school_outlined),
            ('BDT 4.6L', 'Revenue', Icons.payments_outlined),
          ]
        : const [
            ('3', 'My courses', Icons.menu_book_outlined),
            ('1,862', 'Total learners', Icons.people_outline),
            ('14', 'To grade', Icons.assignment_outlined),
            ('4.8', 'Average rating', Icons.star_outline),
          ];
    final courses = admin
        ? ManagementSamples.allCourses
        : ManagementSamples.instructorCourses;
    return WorkspacePage(
      children: [
        WorkspaceHeader(
          title: user.name,
          user: user,
          subtitle: admin ? 'Platform overview,' : 'Teaching workspace,',
          onNotifications: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => NotificationsScreen(role: user.role),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.md),
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        Text(
          admin ? 'Platform overview' : 'Dashboard',
          style: TextFontStyle.sectionTitle,
        ),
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
                  accent: accent,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: MetricCard(
                  value: metrics[i + 1].$1,
                  label: metrics[i + 1].$2,
                  icon: metrics[i + 1].$3,
                  accent: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
        ],
        AppCard(
          onTap: () => context.read<RoleNavigationCubit>().open(
            admin ? RoleDestination.courses : RoleDestination.assessments,
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.warningSoft,
                child: const Icon(
                  Icons.assignment_late_outlined,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      admin
                          ? 'Draft courses need attention'
                          : '14 submissions waiting',
                      style: TextFontStyle.cardTitle,
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Text(
                      admin ? 'Review course status' : 'Review pending grading',
                      style: TextFontStyle.caption,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.sectionGap),
        SectionHeader(
          title: admin ? 'Top courses' : 'My courses',
          actionLabel: 'View all',
          onAction: () => context.read<RoleNavigationCubit>().open(
            admin ? RoleDestination.courses : RoleDestination.myCourses,
          ),
        ),
        for (final course in courses.take(2)) ...[
          const SizedBox(height: AppSizes.md),
          ManagedCourseCard(course: course, admin: admin),
        ],
        if (!admin) ...[
          const SizedBox(height: AppSizes.sectionGap),
          const SectionHeader(title: 'Recent activity'),
          const SizedBox(height: AppSizes.md),
          InstructorActionTile(
            title: 'New submission',
            subtitle: 'Arifa Rahman submitted Build a profile screen.',
            icon: Icons.assignment_outlined,
            onTap: () => context.read<RoleNavigationCubit>().open(
              RoleDestination.assessments,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          InstructorActionTile(
            title: 'Discussion question',
            subtitle: 'Rahim Uddin asked about list rebuilding.',
            icon: Icons.forum_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => InstructorDiscussionScreen(
                  course: ManagementSamples.instructorCourses.first,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.md),
          InstructorActionTile(
            title: 'New enrollments',
            subtitle: 'View sample learner progress.',
            icon: Icons.people_outline,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => LearnerRosterScreen(
                  course: ManagementSamples.instructorCourses.first,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
