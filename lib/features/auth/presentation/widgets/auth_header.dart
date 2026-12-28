import 'package:flutter/material.dart';

import '../../../../common_widgets/app_svg.dart';
import '../../../../constants/app_assets.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.iconColor = AppColors.primary,
    this.iconBackground = AppColors.primarySoft,
  });

  final String title;
  final String subtitle;
  final IconData? icon;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (icon == null)
        const AppSvg(asset: AppAssets.brandMark, size: 72)
      else
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(21),
          ),
          child: Icon(icon, color: iconColor, size: 34),
        ),
      const SizedBox(height: AppSizes.lg),
      Semantics(
        header: true,
        child: Text(
          title,
          style: TextFontStyle.headline,
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: AppSizes.sm),
      Text(
        subtitle,
        style: TextFontStyle.body.copyWith(color: AppColors.textSecondary),
        textAlign: TextAlign.center,
      ),
    ],
  );
}
