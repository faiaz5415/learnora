import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/section_header.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/metric_card.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../../shared_account/presentation/notifications_screen.dart';
import '../bloc/catalog_cubit.dart';
import 'assessments_screen.dart';
import 'learning_progress_screen.dart';
import 'widgets/student_action_tile.dart';
import 'widgets/continue_learning_card.dart';
import 'widgets/course_feed_content.dart';

class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key, required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning,'
        : hour < 18
        ? 'Good afternoon,'
        : 'Good evening,';
    final enrolled = context.watch<MyCoursesCubit>().state;
    final featured = context.watch<FeaturedCoursesCubit>().state;
    final resume = enrolled.courses
        .where((course) => !course.completed)
        .firstOrNull;
    void explore() =>
        context.read<RoleNavigationCubit>().open(RoleDestination.explore);
    return WorkspacePage(
      onRefresh: () async {
        await Future.wait([
          context.read<MyCoursesCubit>().refresh(),
          context.read<FeaturedCoursesCubit>().refresh(),
        ]);
      },
      children: [
        WorkspaceHeader(
          user: user,
          title: user.name,
          subtitle: greeting,
          onNotifications: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        const SectionHeader(title: 'Continue learning'),
        const SizedBox(height: AppSizes.sm),
        if (resume != null)
          ContinueLearningCard(
            course: resume,
            onResume: () => openCourseDetail(context, resume),
          )
        else
          CourseFeedContent(
            state: enrolled,
            courses: const [],
            emptyTitle: 'Ready to learn?',
            emptyMessage: 'Explore courses or review your completed courses.',
            onEmpty: explore,
            onRetry: context.read<MyCoursesCubit>().refresh,
          ),
        const SizedBox(height: AppSizes.lg),
        if (enrolled.isLoaded)
          MetricCard(
            value: '${enrolled.total}',
            label: 'Enrolled courses',
            icon: Icons.menu_book_outlined,
            accent: AppColors.primary,
          ),
        const SizedBox(height: AppSizes.sectionGap),
        StudentActionTile(
          title: 'Assessments',
          subtitle: 'Practice quizzes and assignments',
          icon: Icons.quiz_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const AssessmentsScreen()),
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        StudentActionTile(
          title: 'Learning progress',
          subtitle: 'See your course-wise completion',
          icon: Icons.insights_outlined,
          onTap: () => openLearningProgress(context),
        ),
        const SizedBox(height: AppSizes.sectionGap),
        SectionHeader(
          title: 'My Learning',
          actionLabel: 'View all',
          onAction: () => context.read<RoleNavigationCubit>().open(
            RoleDestination.learning,
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        if (enrolled.courses.isNotEmpty)
          CourseFeedContent(
            state: enrolled,
            courses: enrolled.courses.take(2).toList(),
            emptyTitle: 'No enrolled courses',
            emptyMessage: 'Your courses appear here.',
            onRetry: context.read<MyCoursesCubit>().refresh,
          ),
        const SizedBox(height: AppSizes.sectionGap),
        SectionHeader(
          title: 'Available courses',
          actionLabel: 'Explore',
          onAction: explore,
        ),
        const SizedBox(height: AppSizes.sm),
        CourseFeedContent(
          state: featured,
          courses: featured.courses.take(2).toList(),
          emptyTitle: 'No courses available',
          emptyMessage: 'Check back later for new courses.',
          onRetry: context.read<FeaturedCoursesCubit>().refresh,
        ),
      ],
    );
  }
}
