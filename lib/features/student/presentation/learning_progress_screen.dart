import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/metric_card.dart';
import '../data/student_ui_samples.dart';
import 'course_detail_screen.dart';
import 'widgets/student_detail_page.dart';

class LearningProgressScreen extends StatelessWidget {
  const LearningProgressScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final courses = StudentUiSamples.enrolled;
    final completed = courses.where((course) => course.completed).length;
    final lessons = courses.fold<int>(
      0,
      (sum, course) => sum + (course.completedLessons ?? 0),
    );
    final total = courses.fold<int>(
      0,
      (sum, course) => sum + course.lessonCount,
    );
    return StudentDetailPage(
      title: 'Learning progress',
      children: [
        const StatusBanner(
          title: 'Progress sync not connected',
          message:
              'Real progress, pending changes and last synced time will be loaded from your account and local storage.',
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Overall progress', style: TextFontStyle.sectionTitle),
              const SizedBox(height: AppSizes.lg),
              Row(
                children: [
                  SizedBox(
                    width: 88,
                    height: 88,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: total == 0 ? 0 : lessons / total,
                            strokeWidth: 8,
                            backgroundColor: AppColors.primarySoft,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          '${total == 0 ? 0 : (lessons / total * 100).round()}%',
                          style: TextFontStyle.headline,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSizes.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$lessons of $total lessons',
                          style: TextFontStyle.cardTitle,
                        ),
                        Text(
                          'Across your enrolled courses',
                          style: TextFontStyle.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MetricCard(
                value: '$completed',
                label: 'Courses completed',
                icon: Icons.check_circle_outline,
                accent: AppColors.secondary,
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: MetricCard(
                value: '${courses.length - completed}',
                label: 'In progress',
                icon: Icons.menu_book_outlined,
                accent: AppColors.primary,
              ),
            ),
          ],
        ),
        Text('Course breakdown', style: TextFontStyle.sectionTitle),
        for (final course in courses)
          AppCard(
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => CourseDetailScreen(course: course),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(course.title, style: TextFontStyle.cardTitle),
                    ),
                    Text(
                      '${course.percentage}%',
                      style: TextFontStyle.bodyStrong.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),
                LinearProgressIndicator(
                  value: course.progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: AppSizes.sm),
                Text(
                  '${course.completedLessons} of ${course.lessonCount} lessons',
                  style: TextFontStyle.caption,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
