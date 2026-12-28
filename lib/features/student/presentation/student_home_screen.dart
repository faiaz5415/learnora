import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/section_header.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/metric_card.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../../shared_account/presentation/notifications_screen.dart';
import '../data/student_ui_samples.dart';
import 'course_detail_screen.dart';
import 'lesson_screen.dart';
import 'assessments_screen.dart';
import 'learning_progress_screen.dart';
import 'widgets/student_action_tile.dart';
import 'widgets/continue_learning_card.dart';
import 'widgets/course_card.dart';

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
    final enrolled = StudentUiSamples.enrolled;
    final resume = enrolled.firstWhere((course) => !course.completed);
    final active = enrolled.where((course) => !course.completed).length;
    final completedLessons = enrolled.fold<int>(
      0,
      (total, course) => total + (course.completedLessons ?? 0),
    );
    return WorkspacePage(
      children: [
        WorkspaceHeader(
          user: user,
          title: user.name,
          subtitle: greeting,
          onNotifications: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
        ),
        const SizedBox(height: AppSizes.md),
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        const SectionHeader(title: 'Continue learning'),
        const SizedBox(height: AppSizes.sm),
        ContinueLearningCard(
          course: resume,
          onResume: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => LessonScreen(
                course: resume,
                lesson: StudentUiSamples.lessonsFor(
                  resume,
                ).firstWhere((lesson) => !lesson.complete),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MetricCard(
                value: '$active',
                label: 'Courses in progress',
                icon: Icons.menu_book_outlined,
                accent: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: MetricCard(
                value: '$completedLessons',
                label: 'Lessons completed',
                icon: Icons.check_circle_outline,
                accent: AppColors.secondary,
              ),
            ),
          ],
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
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const LearningProgressScreen()),
          ),
        ),
        const SizedBox(height: AppSizes.sectionGap),
        SectionHeader(
          title: 'My Learning',
          actionLabel: 'View all',
          onAction: () => context.read<RoleNavigationCubit>().open(
            RoleDestination.learning,
          ),
        ),
        for (final course in enrolled.skip(1).take(2)) ...[
          const SizedBox(height: AppSizes.sm),
          CourseCard(
            course: course,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => CourseDetailScreen(course: course),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSizes.sectionGap),
        SectionHeader(
          title: 'Available courses',
          actionLabel: 'Explore',
          onAction: () =>
              context.read<RoleNavigationCubit>().open(RoleDestination.explore),
        ),
        for (final course in StudentUiSamples.discover.take(2)) ...[
          const SizedBox(height: AppSizes.sm),
          CourseCard(
            course: course,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => CourseDetailScreen(course: course),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
