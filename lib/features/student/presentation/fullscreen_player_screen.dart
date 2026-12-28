import 'package:flutter/material.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../model/learning_course.dart';
import 'widgets/course_cover.dart';

/// Responsive player preview. Actual playback and rotation control need the media layer.
class FullscreenPlayerScreen extends StatelessWidget {
  const FullscreenPlayerScreen({
    super.key,
    required this.course,
    required this.lesson,
    required this.resumed,
  });
  final LearningCourse course;
  final LearningLesson lesson;
  final bool resumed;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.playerBackground,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Exit fullscreen',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
                ),
                Expanded(
                  child: Text(
                    lesson.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextFontStyle.bodyStrong.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.md),
              ],
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth,
                    maxHeight: constraints.maxHeight * .70,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CourseCover(subject: course.cover, aspectRatio: 16 / 9),
                      const CircleAvatar(
                        radius: 28,
                        backgroundColor: Color(0xDDFFFFFF),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          size: 40,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              child: LinearProgressIndicator(
                value: resumed ? .69 : 0,
                backgroundColor: const Color(0x44FFFFFF),
                color: AppColors.primary,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Wrap(
                spacing: AppSizes.md,
                alignment: WrapAlignment.center,
                children: [
                  Text(
                    '${resumed ? '12:40' : '0:00'} / ${lesson.duration}',
                    style: TextFontStyle.caption.copyWith(color: Colors.white),
                  ),
                  Text(
                    'Playback preview',
                    style: TextFontStyle.caption.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
