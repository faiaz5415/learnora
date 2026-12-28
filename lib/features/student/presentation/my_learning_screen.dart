import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/state_view.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/learning_filter_cubit.dart';
import '../data/student_ui_samples.dart';
import 'course_detail_screen.dart';
import 'widgets/course_card.dart';
import 'widgets/filter_chips.dart';

class MyLearningScreen extends StatelessWidget {
  const MyLearningScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LearningFilterCubit(),
    child: BlocBuilder<LearningFilterCubit, LearningFilter>(
      builder: (context, filter) {
        const labels = ['All', 'In progress', 'Completed'];
        final courses = StudentUiSamples.enrolled
            .where(
              (course) => switch (filter) {
                LearningFilter.all => true,
                LearningFilter.inProgress => !course.completed,
                LearningFilter.completed => course.completed,
              },
            )
            .toList();
        return WorkspacePage(
          children: [
            const WorkspaceHeader(title: 'My Learning'),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Continue your courses at your own pace.',
              style: TextFontStyle.caption,
            ),
            const SizedBox(height: AppSizes.md),
            const SampleDataLabel(),
            const SizedBox(height: AppSizes.md),
            FilterChips(
              items: labels,
              selected: labels[filter.index],
              onSelected: (label) => context.read<LearningFilterCubit>().select(
                LearningFilter.values[labels.indexOf(label)],
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            if (courses.isEmpty)
              StateView(
                title: 'No courses here yet',
                message: 'Your enrolled courses will appear here.',
                icon: Icons.menu_book_outlined,
                actionLabel: 'Explore courses',
                onAction: () => context.read<RoleNavigationCubit>().open(
                  RoleDestination.explore,
                ),
              )
            else
              for (final course in courses) ...[
                CourseCard(
                  course: course,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => CourseDetailScreen(course: course),
                    ),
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
