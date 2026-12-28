import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import 'widgets/instructor_page.dart';

class MediaLibraryScreen extends StatelessWidget {
  const MediaLibraryScreen({super.key});
  @override
  Widget build(BuildContext context) => InstructorPage(
    title: 'Media library',
    children: [
      const StatusBanner(
        title: 'Sample uploads',
        message:
            'Upload progress, processing status and available files will be connected to the media API. No files have been uploaded.',
      ),
      for (final file in [
        (
          'lesson-intro.mp4',
          'Video | 96 MB',
          'Ready',
          StatusTone.success,
          Icons.videocam_outlined,
        ),
        (
          'widget-handout.pdf',
          'PDF | 2 MB',
          'Ready',
          StatusTone.success,
          Icons.picture_as_pdf_outlined,
        ),
        (
          'layout-demo.mp4',
          'Video | 64 MB',
          'Processing',
          StatusTone.warning,
          Icons.hourglass_empty,
        ),
        (
          'interview.mp3',
          'Audio | 14 MB',
          'Failed',
          StatusTone.error,
          Icons.headphones,
        ),
      ])
        AppCard(
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.secondarySoft,
                child: Icon(file.$5, color: AppColors.secondary),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(file.$1, style: TextFontStyle.cardTitle),
                    Text(file.$2, style: TextFontStyle.caption),
                    const SizedBox(height: AppSizes.sm),
                    StatusChip(label: file.$3, tone: file.$4),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
    bottom: const CustomButton(
      title: 'Upload media',
      icon: Icons.upload_outlined,
      onPressed: null,
    ),
  );
}
