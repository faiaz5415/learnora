import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';

import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/learning_filter_cubit.dart';
import '../bloc/catalog_cubit.dart';
import 'widgets/course_feed_content.dart';
import 'learning_progress_screen.dart';
import 'widgets/student_action_tile.dart';

import 'widgets/filter_chips.dart';

class MyLearningScreen extends StatelessWidget {
  const MyLearningScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LearningFilterCubit(),
    child: BlocBuilder<LearningFilterCubit, LearningFilter>(
      builder: (context, filter) {
        const labels = ['All', 'In progress', 'Completed'];
        final state = context.watch<MyCoursesCubit>().state;
        final courses = state.courses
            .where(
              (course) => switch (filter) {
                LearningFilter.all => true,
                LearningFilter.inProgress => !course.completed,
                LearningFilter.completed => course.completed,
              },
            )
            .toList();
        return WorkspacePage(
          onRefresh: context.read<MyCoursesCubit>().refresh,
          children: [
            const WorkspaceHeader(title: 'My Learning'),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Continue your courses at your own pace.',
              style: TextFontStyle.caption,
            ),
            const SizedBox(height: AppSizes.md),
            StudentActionTile(
              title: 'Learning progress',
              subtitle: 'View your course and lesson completion',
              icon: Icons.insights_outlined,
              onTap: () => openLearningProgress(context),
            ),
            const SizedBox(height: AppSizes.md),
            FilterChips(
              items: labels,
              selected: labels[filter.index],
              onSelected: (label) => context.read<LearningFilterCubit>().select(
                LearningFilter.values[labels.indexOf(label)],
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            CourseFeedContent(
              state: state,
              courses: courses,
              emptyTitle: 'No courses here yet',
              emptyMessage: 'Your enrolled courses will appear here.',
              onEmpty: () => context.read<RoleNavigationCubit>().open(
                RoleDestination.explore,
              ),
              onRetry: context.read<MyCoursesCubit>().refresh,
              onLoadMore: context.read<MyCoursesCubit>().loadMore,
            ),
          ],
        );
      },
    ),
  );
}
