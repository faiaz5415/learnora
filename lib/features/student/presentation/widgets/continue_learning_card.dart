import 'package:flutter/material.dart';

import '../../../../common_widgets/app_card.dart';
import '../../../../common_widgets/custom_button.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../model/learning_course.dart';
import 'course_cover.dart';

class ContinueLearningCard extends StatelessWidget {
  const ContinueLearningCard({
    super.key,
    required this.course,
    required this.onResume,
  });
  final LearningCourse course;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSizes.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            CourseCover(
              subject: course.cover,
              thumbnailUrl: course.thumbnailUrl,
              aspectRatio: 2.1,
            ),
            PositionedDirectional(
              top: 10,
              start: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  child: Text(
                    course.category,
                    style: TextFontStyle.caption.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        Text(course.title, style: TextFontStyle.cardTitle),
        const SizedBox(height: AppSizes.xs),
        Text(
          'Lesson ${(course.completedLessons ?? 0) + 1}: ${course.nextLesson ?? 'Start learning'}',
          style: TextFontStyle.body,
        ),
        const SizedBox(height: AppSizes.sm),
        if (course.id == 'sample-flutter')
          Text('Stopped at 12:40 of 18:24', style: TextFontStyle.caption),
        const SizedBox(height: AppSizes.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: course.progress),
        ),
        const SizedBox(height: AppSizes.md),
        CustomButton(
          title: course.isRemote ? 'Open course' : 'Resume lesson',
          icon: Icons.play_arrow_rounded,
          onPressed: onResume,
        ),
      ],
    ),
  );
}
