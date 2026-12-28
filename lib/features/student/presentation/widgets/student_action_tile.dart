import 'package:flutter/material.dart';
import '../../../../common_widgets/app_card.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';

class StudentActionTile extends StatelessWidget {
  const StudentActionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
    this.trailing,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primarySoft,
          child: Icon(icon, color: AppColors.primary),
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
        if (trailing != null) ...[
          const SizedBox(width: AppSizes.sm),
          trailing!,
        ] else if (onTap != null)
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      ],
    ),
  );
}
