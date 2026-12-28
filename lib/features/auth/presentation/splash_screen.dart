import 'package:flutter/material.dart';

import '../../../common_widgets/app_svg.dart';
import '../../../constants/app_assets.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_constants.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.primary,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.xxxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.sm),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const AppSvg(asset: AppAssets.brandMark, size: 80),
              ),
              const SizedBox(height: AppSizes.lg),
              Text(
                AppConstants.appName,
                style: TextFontStyle.display.copyWith(color: AppColors.surface),
              ),
              const SizedBox(height: AppSizes.sm),
              Text(
                'Learning first, even on a weak connection.',
                style: TextFontStyle.body.copyWith(
                  color: AppColors.primarySoft,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.xxxl),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.surface,
                  semanticsLabel: 'Restoring your session',
                ),
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                'Restoring your session...',
                style: TextFontStyle.caption.copyWith(color: AppColors.surface),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
