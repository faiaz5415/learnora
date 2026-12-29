import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../data/student_ui_samples.dart';
import '../model/learning_course.dart';
import '../repository/course_repository.dart';
import '../../../helpers/di.dart';
import 'live_course_detail_screen.dart';
import 'lesson_screen.dart';
import 'assessments_screen.dart';
import 'discussion_screen.dart';
import 'notes_screen.dart';
import 'certificates_screen.dart';
import 'widgets/student_action_tile.dart';
import 'checkout_screen.dart';
import 'widgets/course_cover.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({
    super.key,
    required this.course,
    this.repository,
    this.onEnrollmentChanged,
  });
  final LearningCourse course;
  final CourseRepository? repository;
  final VoidCallback? onEnrollmentChanged;

  void _open(BuildContext context, LearningLesson lesson) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => LessonScreen(course: course, lesson: lesson),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (course.isRemote) {
      return LiveCourseDetailScreen(
        course: course,
        repository: repository ?? locator<CourseRepository>(),
        onEnrollmentChanged: onEnrollmentChanged,
      );
    }
    final lessons = StudentUiSamples.lessonsFor(course);
    final resume = lessons.firstWhere(
      (lesson) => !lesson.complete,
      orElse: () => lessons.first,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(course.enrolled ? 'Course overview' : 'Course detail'),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.lg),
          child: course.enrolled
              ? CustomButton(
                  title: course.completed
                      ? 'Review lessons'
                      : 'Continue learning',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => _open(context, resume),
                )
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.priceLabel,
                            style: TextFontStyle.headline,
                          ),
                          Text(
                            course.price == 0
                                ? 'Free course'
                                : 'One-time payment',
                            style: TextFontStyle.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: CustomButton(
                        title: course.price == 0 ? 'Enroll free' : 'Enroll now',
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => CheckoutScreen(course: course),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const SampleDataLabel(),
          const SizedBox(height: AppSizes.md),
          CourseCover(subject: course.cover, aspectRatio: 16 / 9),
          const SizedBox(height: AppSizes.lg),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(label: course.category, icon: Icons.category_outlined),
              StatusChip(label: course.level, icon: Icons.bar_chart),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          Text(course.title, style: TextFontStyle.headline),
          const SizedBox(height: AppSizes.sm),
          Text('By ${course.instructor}', style: TextFontStyle.body),
          const SizedBox(height: AppSizes.sm),
          Wrap(
            spacing: AppSizes.md,
            runSpacing: AppSizes.xs,
            children: [
              Text(
                '${course.lessonCount} lessons',
                style: TextFontStyle.caption,
              ),
              Text(
                '${course.studentCount} learners',
                style: TextFontStyle.caption,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: AppColors.warning,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${course.rating} (${course.ratingCount})',
                    style: TextFontStyle.caption,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sectionGap),
          if (course.enrolled) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your learning progress',
                    style: TextFontStyle.cardTitle,
                  ),
                  const SizedBox(height: AppSizes.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: course.progress),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    '${course.completedLessons} of ${course.lessonCount} lessons completed',
                    style: TextFontStyle.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            StudentActionTile(
              title: 'Assessments',
              subtitle: 'Quizzes and assignments',
              icon: Icons.quiz_outlined,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => AssessmentsScreen(course: course),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.sm),
            StudentActionTile(
              title: 'Course discussion',
              subtitle: 'Ask questions and learn together',
              icon: Icons.forum_outlined,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => DiscussionScreen(course: course),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.sm),
            StudentActionTile(
              title: 'Course notes',
              subtitle: 'Review your learning notes',
              icon: Icons.note_alt_outlined,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => NotesScreen(course: course.title),
                ),
              ),
            ),
            if (course.completed) ...[
              const SizedBox(height: AppSizes.sm),
              StudentActionTile(
                title: 'Certificate',
                subtitle: 'Preview course completion certificate',
                icon: Icons.workspace_premium_outlined,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => CertificatePreviewScreen(course: course),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSizes.sectionGap),
          ],
          Text('About this course', style: TextFontStyle.sectionTitle),
          const SizedBox(height: AppSizes.sm),
          Text(course.description, style: TextFontStyle.body),
          const SizedBox(height: AppSizes.sectionGap),
          Text(
            course.enrolled ? 'Lessons' : 'Lesson preview',
            style: TextFontStyle.sectionTitle,
          ),
          Text('Sample curriculum', style: TextFontStyle.caption),
          const SizedBox(height: AppSizes.md),
          for (var i = 0; i < lessons.length; i++) ...[
            _LessonTile(
              lesson: lessons[i],
              number: i + 1,
              locked: !course.enrolled && !lessons[i].preview,
              onTap: () => _open(context, lessons[i]),
            ),
            const SizedBox(height: AppSizes.sm),
          ],
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.number,
    required this.locked,
    required this.onTap,
  });
  final LearningLesson lesson;
  final int number;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (lesson.kind) {
      LessonKind.video => Icons.play_circle_outline,
      LessonKind.audio => Icons.headphones,
      LessonKind.article => Icons.article_outlined,
      LessonKind.pdf => Icons.picture_as_pdf_outlined,
    };
    return AppCard(
      onTap: locked ? null : onTap,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySoft,
            child: Icon(
              locked ? Icons.lock_outline : icon,
              color: AppColors.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$number. ${lesson.title}',
                  style: TextFontStyle.bodyStrong,
                ),
                const SizedBox(height: 3),
                Text(
                  '${lesson.kind.name.toUpperCase()} - ${lesson.duration}',
                  style: TextFontStyle.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            locked
                ? Icons.lock_outline
                : lesson.complete
                ? Icons.check_circle_outline
                : Icons.chevron_right,
            size: 20,
            color: lesson.complete && !locked
                ? AppColors.success
                : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
