import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_assets.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../model/management_sample.dart';
import '../../instructor/presentation/course_editor_screen.dart';
import '../../instructor/presentation/instructor_course_workspace.dart';
import '../../../common_widgets/custom_button.dart';
import 'widgets/management_filters.dart';

export 'widgets/management_filters.dart';

class ManagementFilterCubit extends Cubit<String> {
  ManagementFilterCubit() : super('All');
  void select(String value) => emit(value);
}

class ManagedCoursesScreen extends StatelessWidget {
  const ManagedCoursesScreen({super.key, required this.admin});
  final bool admin;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ManagementFilterCubit(),
    child: BlocBuilder<ManagementFilterCubit, String>(
      builder: (context, filter) {
        final courses =
            (admin
                    ? ManagementSamples.allCourses
                    : ManagementSamples.instructorCourses)
                .where((course) => filter == 'All' || course.status == filter);
        return WorkspacePage(
          children: [
            WorkspaceHeader(title: admin ? 'Courses' : 'My Courses'),
            const SizedBox(height: AppSizes.md),
            const SampleDataLabel(),
            const SizedBox(height: AppSizes.lg),
            if (!admin) ...[
              CustomButton(
                title: 'Create course',
                icon: Icons.add,
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => const CourseEditorScreen()),
                ),
              ),
              const SizedBox(height: AppSizes.md),
            ],
            ManagementFilters(
              labels: const ['All', 'Published', 'Draft', 'Archived'],
              selected: filter,
              onSelected: context.read<ManagementFilterCubit>().select,
            ),
            const SizedBox(height: AppSizes.md),
            for (final course in courses) ...[
              ManagedCourseCard(course: course, admin: admin),
              const SizedBox(height: AppSizes.md),
            ],
            if (courses.isEmpty)
              const StatusBanner(
                title: 'No courses match',
                message: 'Choose another course status.',
              ),
          ],
        );
      },
    ),
  );
}

class ManagedCourseCard extends StatelessWidget {
  const ManagedCourseCard({
    super.key,
    required this.course,
    required this.admin,
  });
  final ManagementCourse course;
  final bool admin;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: () => Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => admin
            ? ManagedCourseDetails(course: course, admin: true)
            : InstructorCourseWorkspace(course: course),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          height: 68,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SvgPicture.asset(
              AppAssets.cover(course.subject),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(course.title, style: TextFontStyle.cardTitle),
              const SizedBox(height: AppSizes.xs),
              if (admin) Text(course.instructor, style: TextFontStyle.caption),
              Text(
                '${course.lessons} lessons - ${course.learners} learners',
                style: TextFontStyle.caption,
              ),
              const SizedBox(height: AppSizes.sm),
              StatusChip(
                label: course.status,
                tone: course.status == 'Published'
                    ? StatusTone.success
                    : course.status == 'Draft'
                    ? StatusTone.warning
                    : StatusTone.info,
              ),
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right,
          color: AppColors.textSecondary,
          size: 20,
        ),
      ],
    ),
  );
}

class ManagedCourseDetails extends StatelessWidget {
  const ManagedCourseDetails({
    super.key,
    required this.course,
    required this.admin,
  });
  final ManagementCourse course;
  final bool admin;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(admin ? 'Course detail' : 'Course workspace')),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: SvgPicture.asset(
              AppAssets.cover(course.subject),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        Text(course.title, style: TextFontStyle.headline),
        const SizedBox(height: AppSizes.sm),
        Text(course.instructor, style: TextFontStyle.caption),
        const SizedBox(height: AppSizes.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Course status', style: TextFontStyle.sectionTitle),
              const SizedBox(height: AppSizes.md),
              StatusChip(
                label: course.status,
                tone: course.status == 'Published'
                    ? StatusTone.success
                    : StatusTone.warning,
              ),
              const Divider(height: 24),
              _DetailRow(label: 'Lessons', value: '${course.lessons}'),
              const SizedBox(height: AppSizes.sm),
              _DetailRow(
                label: 'Learners enrolled',
                value: '${course.learners}',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        const StatusBanner(
          title: 'Course management',
          message:
              'Course authoring, learner rosters and status changes will be connected in the management UI and API phases.',
        ),
      ],
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: TextFontStyle.body)),
      Text(value, style: TextFontStyle.bodyStrong),
    ],
  );
}
