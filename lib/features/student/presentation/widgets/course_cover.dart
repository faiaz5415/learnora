import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../constants/app_assets.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';

class CourseCover extends StatelessWidget {
  const CourseCover({
    super.key,
    required this.subject,
    this.aspectRatio = 150 / 108,
  });
  final String subject;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppSizes.thumbnailRadius),
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: ColoredBox(
        color: AppColors.primarySoft,
        child: SvgPicture.asset(
          AppAssets.cover(subject),
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    ),
  );
}
