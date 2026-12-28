// Development-only component catalog. Not referenced by the production entry point.
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'common_widgets/app_card.dart';
import 'common_widgets/custom_button.dart';
import 'common_widgets/custom_text_field.dart';
import 'common_widgets/section_header.dart';
import 'common_widgets/skeleton_card.dart';
import 'common_widgets/state_view.dart';
import 'common_widgets/status_banner.dart';
import 'common_widgets/status_chip.dart';
import 'constants/app_colors.dart';
import 'constants/app_constants.dart';
import 'constants/app_sizes.dart';
import 'constants/custom_theme.dart';
import 'constants/text_font_style.dart';

void main() => runApp(const DesignSystemPreviewApp());

class DesignSystemPreviewApp extends StatelessWidget {
  const DesignSystemPreviewApp({super.key});

  @override
  Widget build(BuildContext context) => ScreenUtilInit(
    designSize: const Size(AppConstants.designWidth, AppConstants.designHeight),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (_, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: CustomTheme.light,
      home: const DesignSystemPreview(),
    ),
  );
}

class DesignSystemPreview extends StatelessWidget {
  const DesignSystemPreview({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Learnora components')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          Text('Learn anywhere', style: TextFontStyle.display),
          const SizedBox(height: AppSizes.sm),
          Text('Shared design system', style: TextFontStyle.body),
          const SizedBox(height: AppSizes.sectionGap),
          const SectionHeader(title: 'Palette'),
          const Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              _Swatch('Student', AppColors.primary),
              _Swatch('Instructor', AppColors.secondary),
              _Swatch('Admin', AppColors.adminAccent),
              _Swatch('Success', AppColors.success),
              _Swatch('Warning', AppColors.warning),
              _Swatch('Error', AppColors.error),
            ],
          ),
          const SizedBox(height: AppSizes.sectionGap),
          const SectionHeader(title: 'Buttons & fields'),
          CustomButton(
            title: 'Continue learning',
            icon: Icons.play_arrow,
            onPressed: () => _showPreviewMessage(context),
          ),
          const SizedBox(height: AppSizes.sm),
          CustomButton(
            title: 'Browse courses',
            variant: CustomButtonVariant.secondary,
            onPressed: () => _showPreviewMessage(context),
          ),
          const SizedBox(height: AppSizes.sm),
          const CustomButton(title: 'Saving', onPressed: null, isLoading: true),
          const SizedBox(height: AppSizes.lg),
          const CustomTextField(
            label: 'Email address',
            hint: 'name@example.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icon(Icons.mail_outline),
          ),
          const SizedBox(height: AppSizes.sectionGap),
          const SectionHeader(title: 'Learning states'),
          const StatusBanner(
            title: 'You are offline',
            message: 'Your saved lessons are available.',
            tone: StatusTone.warning,
            icon: Icons.wifi_off,
          ),
          const SizedBox(height: AppSizes.sm),
          const StatusBanner(
            title: 'Progress synced',
            message: 'All changes are up to date.',
            tone: StatusTone.success,
          ),
          const SizedBox(height: AppSizes.sm),
          StatusBanner(
            title: 'Unable to connect',
            message: 'Your progress stays on this device.',
            tone: StatusTone.error,
            actionLabel: 'Retry',
            onAction: () => _showPreviewMessage(context),
          ),
          const SizedBox(height: AppSizes.md),
          const Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              StatusChip(
                label: 'Downloaded',
                tone: StatusTone.success,
                icon: Icons.download_done,
              ),
              StatusChip(label: 'Pending sync', tone: StatusTone.warning),
              StatusChip(label: 'Preview', tone: StatusTone.info),
            ],
          ),
          const SizedBox(height: AppSizes.sectionGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Flutter Foundations', style: TextFontStyle.cardTitle),
                const SizedBox(height: AppSizes.sm),
                const LinearProgressIndicator(
                  value: .64,
                  semanticsLabel: 'Learning progress',
                ),
                const SizedBox(height: AppSizes.sm),
                Text('64% completed', style: TextFontStyle.caption),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.md),
          const SkeletonCard(semanticLabel: 'Loading courses'),
          const SizedBox(height: AppSizes.sectionGap),
          StateView(
            title: 'No downloads yet',
            message: 'Save a lesson to continue learning without a connection.',
            icon: Icons.download_outlined,
            actionLabel: 'Explore courses',
            onAction: () => _showPreviewMessage(context),
          ),
        ],
      ),
    ),
  );

  void _showPreviewMessage(BuildContext context) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Component preview only')));
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.color);
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 100,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 42,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        Text(label, style: TextFontStyle.caption),
      ],
    ),
  );
}
