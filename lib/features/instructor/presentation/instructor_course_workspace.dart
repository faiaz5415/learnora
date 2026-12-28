import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../management/model/management_sample.dart';
import '../../student/presentation/widgets/course_cover.dart';
import 'course_editor_screen.dart';
import 'lesson_manager_screen.dart';
import 'learner_roster_screen.dart';
import 'instructor_assessments_screen.dart';
import 'instructor_discussion_screen.dart';
import 'media_library_screen.dart';
import 'widgets/instructor_page.dart';
import 'widgets/instructor_action_tile.dart';

class InstructorCourseWorkspace extends StatelessWidget {
  const InstructorCourseWorkspace({super.key, required this.course});
  final ManagementCourse course;
  @override
  Widget build(BuildContext context) => InstructorPage(
    title: 'Course workspace',
    children: [
      CourseCover(subject: course.subject, aspectRatio: 16 / 9),
      Text(course.title, style: TextFontStyle.headline),
      Text('By ${course.instructor}', style: TextFontStyle.caption),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusChip(
              label: course.status,
              tone: course.status == 'Published'
                  ? StatusTone.success
                  : StatusTone.warning,
            ),
            const SizedBox(height: AppSizes.md),
            Row(
              children: [
                Expanded(
                  child: _CourseMetric(
                    label: 'Lessons',
                    value: '${course.lessons}',
                  ),
                ),
                Expanded(
                  child: _CourseMetric(
                    label: 'Learners',
                    value: '${course.learners}',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      Text('Manage course', style: TextFontStyle.sectionTitle),
      InstructorActionTile(
        title: 'Edit course',
        subtitle: 'Title, description, category and price',
        icon: Icons.edit_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => CourseEditorScreen(course: course)),
        ),
      ),
      InstructorActionTile(
        title: 'Manage lessons',
        subtitle: 'Add, edit and reorder curriculum',
        icon: Icons.menu_book_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => LessonManagerScreen(course: course),
          ),
        ),
      ),
      InstructorActionTile(
        title: 'Learners',
        subtitle: 'Enrollment and lesson progress',
        icon: Icons.people_outline,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => LearnerRosterScreen(course: course),
          ),
        ),
      ),
      InstructorActionTile(
        title: 'Assessments',
        subtitle: 'Quiz, assignments and grading',
        icon: Icons.assignment_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => InstructorAssessmentsScreen(course: course.title),
          ),
        ),
      ),
      InstructorActionTile(
        title: 'Course discussion',
        subtitle: 'Questions and replies',
        icon: Icons.forum_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => InstructorDiscussionScreen(course: course),
          ),
        ),
      ),
      InstructorActionTile(
        title: 'Media library',
        subtitle: 'Video, audio, image and PDF uploads',
        icon: Icons.video_library_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const MediaLibraryScreen()),
        ),
      ),
      const StatusBanner(
        title: 'Status changes need confirmation',
        message:
            'Publishing, archiving and deletion are disabled until ownership and backend validation are connected.',
      ),
      CustomButton(
        title: course.status == 'Published'
            ? 'Unpublish course'
            : 'Publish course',
        onPressed: null,
      ),
      const CustomButton(
        title: 'Archive course',
        variant: CustomButtonVariant.secondary,
        onPressed: null,
      ),
    ],
  );
}

class _CourseMetric extends StatelessWidget {
  const _CourseMetric({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: TextFontStyle.headline.copyWith(color: AppColors.secondary),
      ),
      Text(label, style: TextFontStyle.caption),
    ],
  );
}
