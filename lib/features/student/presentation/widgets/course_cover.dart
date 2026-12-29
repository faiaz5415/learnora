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
    this.thumbnailUrl,
  });
  final String subject;
  final String? thumbnailUrl;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(thumbnailUrl ?? '');
    final fallback = subject.isEmpty
        ? const Icon(
            Icons.menu_book_outlined,
            color: AppColors.primary,
            size: 36,
          )
        : SvgPicture.asset(
            AppAssets.cover(subject),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.thumbnailRadius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: AppColors.primarySoft,
          child:
              uri != null &&
                  uri.hasAuthority &&
                  (uri.scheme == 'https' || uri.scheme == 'http')
              ? Image.network(
                  uri.toString(),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => fallback,
                )
              : fallback,
        ),
      ),
    );
  }
}
