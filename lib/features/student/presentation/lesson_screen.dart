import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../data/student_ui_samples.dart';
import '../model/learning_course.dart';
import 'widgets/course_cover.dart';

class LessonScreen extends StatelessWidget {
  const LessonScreen({super.key, required this.course, required this.lesson});
  final LearningCourse course;
  final LearningLesson lesson;

  @override
  Widget build(BuildContext context) {
    final lessons = StudentUiSamples.lessonsFor(course);
    final index = lessons.indexWhere((item) => item.title == lesson.title);
    void open(int next) {
      if (next < 0 || next >= lessons.length) return;
      if (!course.enrolled && !lessons[next].preview) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LessonScreen(course: course, lesson: lessons[next]),
        ),
      );
    }

    final media =
        lesson.kind == LessonKind.video || lesson.kind == LessonKind.audio;
    final resumed =
        course.id == 'sample-flutter' &&
        lesson.title == 'Building your first widget tree';
    return Scaffold(
      appBar: AppBar(title: Text(media ? 'Lesson player' : 'Lesson')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const SampleDataLabel(),
          const SizedBox(height: AppSizes.md),
          if (media)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.cardRadius),
              child: ColoredBox(
                color: AppColors.playerBackground,
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        if (lesson.kind == LessonKind.video)
                          CourseCover(
                            subject: course.cover,
                            aspectRatio: 16 / 9,
                          )
                        else
                          const AspectRatio(
                            aspectRatio: 2.2,
                            child: Icon(
                              Icons.headphones,
                              color: AppColors.surface,
                              size: 70,
                            ),
                          ),
                        Container(
                          decoration: const BoxDecoration(
                            color: Color(0xCCFFFFFF),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            tooltip: 'Play lesson',
                            iconSize: 35,
                            onPressed: () =>
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Media playback will be connected in the API phase.',
                                    ),
                                  ),
                                ),
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: LinearProgressIndicator(
                        value: resumed ? .69 : 0,
                        color: AppColors.secondary,
                        backgroundColor: const Color(0x66FFFFFF),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        '${resumed ? '12:40' : '0:00'} / ${lesson.duration}',
                        style: TextFontStyle.caption.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            AppCard(
              child: Column(
                children: [
                  Icon(
                    lesson.kind == LessonKind.pdf
                        ? Icons.picture_as_pdf_outlined
                        : Icons.article_outlined,
                    color: AppColors.primary,
                    size: 54,
                  ),
                  const SizedBox(height: AppSizes.md),
                  Text('Learning material', style: TextFontStyle.sectionTitle),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    'Content will be loaded from the lesson API.',
                    style: TextFontStyle.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSizes.lg),
          Text(lesson.title, style: TextFontStyle.headline),
          const SizedBox(height: AppSizes.sm),
          Text(course.title, style: TextFontStyle.caption),
          const SizedBox(height: AppSizes.lg),
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  title: 'Previous',
                  variant: CustomButtonVariant.secondary,
                  onPressed: index > 0 && course.enrolled
                      ? () => open(index - 1)
                      : null,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: CustomButton(
                  title: 'Next lesson',
                  variant: CustomButtonVariant.secondary,
                  onPressed: index + 1 < lessons.length && course.enrolled
                      ? () => open(index + 1)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          const StatusBanner(
            title: 'Sample lesson',
            message:
                'Playback, downloads and progress saving will use the real backend in the API phase.',
          ),
        ],
      ),
    );
  }
}
