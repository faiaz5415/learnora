import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../instructor/presentation/course_editor_screen.dart';
import '../../instructor/presentation/learner_roster_screen.dart';
import '../../management/model/management_sample.dart';
import '../../student/data/student_ui_samples.dart';
import '../../student/model/learning_course.dart';
import '../../student/presentation/widgets/course_cover.dart';
import 'widgets/admin_action_tile.dart';
import 'widgets/admin_confirmation_dialog.dart';
import 'widgets/admin_page.dart';

class AdminCourseDetailScreen extends StatefulWidget {
  const AdminCourseDetailScreen({super.key, required this.course});
  final ManagementCourse course;
  @override
  State<AdminCourseDetailScreen> createState() =>
      _AdminCourseDetailScreenState();
}

class _AdminCourseDetailScreenState extends State<AdminCourseDetailScreen> {
  late String _status;
  @override
  void initState() {
    super.initState();
    _status = widget.course.status;
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    LearningCourse? facts;
    for (final sample in StudentUiSamples.courses) {
      if (sample.title == course.title) {
        facts = sample;
        break;
      }
    }
    return AdminPage(
      title: 'Course detail',
      children: [
        CourseCover(subject: course.subject, aspectRatio: 16 / 9),
        Text(course.title, style: TextFontStyle.headline),
        Text(course.instructor, style: TextFontStyle.caption),
        Wrap(
          spacing: AppSizes.sm,
          runSpacing: AppSizes.sm,
          children: [
            StatusChip(
              label: course.status,
              tone: course.status == 'Published'
                  ? StatusTone.success
                  : StatusTone.warning,
            ),
            if (facts != null) ...[
              StatusChip(label: facts.category),
              StatusChip(label: facts.level),
            ],
          ],
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Course information', style: TextFontStyle.sectionTitle),
              const SizedBox(height: AppSizes.md),
              _Fact(label: 'Lessons', value: '${course.lessons}'),
              _Fact(label: 'Enrolled learners', value: '${course.learners}'),
              if (facts != null) ...[
                _Fact(label: 'Price', value: facts.priceLabel),
                _Fact(
                  label: 'Average rating',
                  value: facts.rating.toStringAsFixed(1),
                ),
              ],
            ],
          ),
        ),
        AdminActionTile(
          title: 'Learner roster',
          subtitle: 'Review example course enrollments',
          icon: Icons.people_outline,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) =>
                  LearnerRosterScreen(course: course, role: AppRole.admin),
            ),
          ),
        ),
        AdminActionTile(
          title: 'Edit course',
          subtitle: 'Review course detail edits',
          icon: Icons.edit_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) =>
                  CourseEditorScreen(course: course, role: AppRole.admin),
            ),
          ),
        ),
        Text('Course visibility', style: TextFontStyle.sectionTitle),
        const StatusBanner(
          title: 'Review-only status changes',
          message:
              'Publishing and archiving will require the server to confirm permissions and the new state.',
        ),
        for (final entry in [
          ('Published', 'Visible in the course catalog'),
          ('Draft', 'Not published'),
          ('Archived', 'Archived course; server controls access'),
        ])
          AppCard(
            onTap: () => setState(() => _status = entry.$1),
            child: Row(
              children: [
                Icon(
                  _status == entry.$1
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _status == entry.$1
                      ? AppColors.adminAccent
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.$1, style: TextFontStyle.bodyStrong),
                      Text(entry.$2, style: TextFontStyle.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        CustomButton(
          title: 'Review status change',
          onPressed: _status == course.status
              ? null
              : () => reviewAdminAction(
                  context,
                  title: 'Review course status',
                  message:
                      'Change ${course.title} from ${course.status} to $_status? No status will be updated in this preview.',
                ),
        ),
        const Divider(),
        AdminActionTile(
          title: 'Delete course',
          subtitle: 'Permanent operation; confirmation required',
          danger: true,
          icon: Icons.delete_outline,
          onTap: () => reviewAdminAction(
            context,
            title: 'Review course deletion',
            message:
                'Delete ${course.title}? A real deletion may affect course access. Server checks and explicit confirmation are required.',
            destructive: true,
            confirmText: 'DELETE',
          ),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSizes.sm),
    child: Row(
      children: [
        Expanded(child: Text(label, style: TextFontStyle.body)),
        Text(value, style: TextFontStyle.bodyStrong),
      ],
    ),
  );
}
