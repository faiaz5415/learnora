import 'package:flutter/material.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';

class AssessmentQueueScreen extends StatelessWidget {
  const AssessmentQueueScreen({super.key});
  static const items = [
    ('Build a profile screen', 'Flutter Foundations', '9 waiting'),
    ('Clean a messy dataset', 'Data Analytics Essentials', '5 waiting'),
    ('Widget basics quiz', 'Flutter Foundations', '10 questions'),
  ];

  @override
  Widget build(BuildContext context) => WorkspacePage(
    children: [
      const WorkspaceHeader(title: 'Assessments'),
      const SizedBox(height: AppSizes.md),
      const SampleDataLabel(),
      const SizedBox(height: AppSizes.lg),
      const StatusBanner(
        title: '14 submissions to grade',
        message: 'Example grading queue for your courses.',
        tone: StatusTone.warning,
      ),
      const SizedBox(height: AppSizes.lg),
      for (final item in items) ...[
        AppCard(
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => _AssessmentSummary(
                title: item.$1,
                course: item.$2,
                status: item.$3,
              ),
            ),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.secondarySoft,
                child: Icon(
                  Icons.assignment_outlined,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.$1, style: TextFontStyle.cardTitle),
                    const SizedBox(height: AppSizes.xs),
                    Text(item.$2, style: TextFontStyle.caption),
                    const SizedBox(height: AppSizes.sm),
                    StatusChip(
                      label: item.$3,
                      tone: item.$3.contains('waiting')
                          ? StatusTone.warning
                          : StatusTone.info,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
      ],
    ],
  );
}

class _AssessmentSummary extends StatelessWidget {
  const _AssessmentSummary({
    required this.title,
    required this.course,
    required this.status,
  });
  final String title, course, status;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assessment details')),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        Text(title, style: TextFontStyle.headline),
        const SizedBox(height: AppSizes.sm),
        Text(course, style: TextFontStyle.caption),
        const SizedBox(height: AppSizes.lg),
        AppCard(child: Text(status, style: TextFontStyle.cardTitle)),
        const SizedBox(height: AppSizes.md),
        const StatusBanner(
          title: 'Assessment management',
          message:
              'The full grading and assessment editor screens will follow in the instructor UI phase.',
        ),
      ],
    ),
  );
}
