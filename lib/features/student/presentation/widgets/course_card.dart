import 'package:flutter/material.dart';

import '../../../../common_widgets/app_card.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../model/learning_course.dart';
import 'course_cover.dart';

class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.course, required this.onTap});
  final LearningCourse course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.all(AppSizes.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 86,
          child: CourseCover(
            subject: course.cover,
            thumbnailUrl: course.thumbnailUrl,
            aspectRatio: 1.05,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(course.title, style: TextFontStyle.cardTitle),
              const SizedBox(height: AppSizes.xs),
              Text(
                '${course.lessonCount} lessons \u2022 ${course.level}',
                style: TextFontStyle.caption,
              ),
              const SizedBox(height: AppSizes.sm),
              if (course.enrolled && course.hasProgress) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: course.progress,
                    color: course.completed
                        ? AppColors.success
                        : AppColors.primary,
                    semanticsLabel: 'Course progress',
                  ),
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  '${course.percentage}% complete',
                  style: TextFontStyle.caption.copyWith(
                    color: course.completed
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ] else if (course.enrolled)
                Text('Enrolled', style: TextFontStyle.caption)
              else
                Wrap(
                  spacing: AppSizes.md,
                  runSpacing: AppSizes.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      course.priceLabel,
                      style: TextFontStyle.bodyStrong.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.warning,
                          size: 16,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${course.rating} (${course.ratingCount})',
                          style: TextFontStyle.caption,
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSizes.xs),
        const Icon(
          Icons.chevron_right,
          size: 19,
          color: AppColors.textSecondary,
        ),
      ],
    ),
  );
}
