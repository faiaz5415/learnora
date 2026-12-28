import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../data/student_ui_samples.dart';
import '../model/learning_course.dart';
import 'widgets/student_action_tile.dart';
import 'widgets/student_detail_page.dart';

class CertificatesScreen extends StatelessWidget {
  const CertificatesScreen({super.key});
  @override
  Widget build(BuildContext context) => StudentDetailPage(
    title: 'Certificates',
    children: [
      const StatusBanner(
        title: 'Earn a certificate',
        message:
            'Complete an enrolled course to become eligible. The backend must confirm eligibility and issue the real certificate.',
      ),
      Text('Eligible sample courses', style: TextFontStyle.sectionTitle),
      for (final course in StudentUiSamples.enrolled.where(
        (course) => course.completed,
      ))
        StudentActionTile(
          title: course.title,
          subtitle: 'Certificate preview',
          icon: Icons.workspace_premium_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => CertificatePreviewScreen(course: course),
            ),
          ),
        ),
      Text('Keep learning', style: TextFontStyle.sectionTitle),
      for (final course in StudentUiSamples.enrolled.where(
        (course) => !course.completed,
      ))
        StudentActionTile(
          title: course.title,
          subtitle: '${course.percentage}% complete',
          icon: Icons.lock_outline,
        ),
    ],
  );
}

class CertificatePreviewScreen extends StatelessWidget {
  const CertificatePreviewScreen({super.key, required this.course});
  final LearningCourse course;
  @override
  Widget build(BuildContext context) => StudentDetailPage(
    title: 'Certificate preview',
    bottom: const CustomButton(title: 'Claim certificate', onPressed: null),
    children: [
      AppCard(
        child: Container(
          padding: const EdgeInsets.all(AppSizes.lg),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.primary),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                size: 64,
                color: AppColors.primary,
              ),
              const SizedBox(height: AppSizes.md),
              Text('Learnora', style: TextFontStyle.headline),
              const SizedBox(height: AppSizes.lg),
              Text(
                'Certificate of completion',
                style: TextFontStyle.sectionTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                course.title,
                style: TextFontStyle.headline,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.xxl),
              Text(
                'SAMPLE - NOT VALID',
                style: TextFontStyle.bodyStrong.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ),
      ),
      const StatusBanner(
        title: 'Not issued yet',
        message:
            'Claiming, downloading the PDF and verification require the official certificate API.',
      ),
    ],
  );
}
