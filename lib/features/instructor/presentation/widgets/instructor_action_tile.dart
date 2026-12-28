import 'package:flutter/material.dart';
import '../../../../common_widgets/app_card.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';

class InstructorActionTile extends StatelessWidget {
  const InstructorActionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.secondarySoft,
          child: Icon(icon, color: AppColors.secondary),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextFontStyle.bodyStrong),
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
