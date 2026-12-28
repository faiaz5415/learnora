import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/state_view.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../instructor/presentation/course_editor_screen.dart';
import '../../management/model/management_sample.dart';
import '../../management/presentation/managed_courses_screen.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/admin_courses_cubit.dart';

class AdminCoursesScreen extends StatelessWidget {
  const AdminCoursesScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AdminCoursesCubit(),
    child: BlocBuilder<AdminCoursesCubit, AdminCoursesState>(
      builder: (context, state) {
        final cubit = context.read<AdminCoursesCubit>();
        final courses = state.apply(ManagementSamples.allCourses);
        return WorkspacePage(
          children: [
            const WorkspaceHeader(
              title: 'Courses',
              subtitle: 'Platform course oversight',
            ),
            const SizedBox(height: AppSizes.md),
            const SampleDataLabel(),
            const SizedBox(height: AppSizes.lg),
            CustomTextField(
              label: 'Search courses',
              hint: 'Course or instructor',
              prefixIcon: const Icon(Icons.search),
              onChanged: cubit.search,
            ),
            const SizedBox(height: AppSizes.md),
            ManagementFilters(
              labels: const ['All', 'Published', 'Draft', 'Archived'],
              selected: state.status,
              onSelected: cubit.filter,
            ),
            const SizedBox(height: AppSizes.md),
            CustomButton(
              title: 'Create course',
              icon: Icons.add,
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const CourseEditorScreen(role: AppRole.admin),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.md),
            Text(
              '${courses.length} matching sample courses',
              style: TextFontStyle.caption,
            ),
            const SizedBox(height: AppSizes.md),
            if (courses.isEmpty)
              const StateView(
                title: 'No matching courses',
                message: 'Change your search or course status.',
                icon: Icons.menu_book_outlined,
              ),
            for (final course in courses) ...[
              ManagedCourseCard(course: course, admin: true),
              const SizedBox(height: AppSizes.md),
            ],
          ],
        );
      },
    ),
  );
}
