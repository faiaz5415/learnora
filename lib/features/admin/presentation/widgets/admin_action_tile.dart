import 'package:flutter/material.dart';
import '../../../../common_widgets/app_card.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';

class AdminActionTile extends StatelessWidget {
  const AdminActionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
    this.danger = false,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: danger
              ? AppColors.errorSoft
              : AppColors.adminAccentSoft,
          child: Icon(
            icon,
            color: danger ? AppColors.error : AppColors.adminAccent,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextFontStyle.bodyStrong.copyWith(
                  color: danger ? AppColors.error : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.xs),
              Text(subtitle, style: TextFontStyle.caption),
            ],
          ),
        ),
        if (onTap != null)
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      ],
    ),
  );
}
