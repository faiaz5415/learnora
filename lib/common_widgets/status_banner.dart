import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../constants/text_font_style.dart';

enum StatusTone {
  info,
  success,
  warning,
  error;

  Color get foreground => switch (this) {
    info => AppColors.info,
    success => AppColors.success,
    warning => AppColors.warning,
    error => AppColors.error,
  };

  Color get background => switch (this) {
    info => AppColors.infoSoft,
    success => AppColors.successSoft,
    warning => AppColors.warningSoft,
    error => AppColors.errorSoft,
  };

  IconData get icon => switch (this) {
    info => Icons.info_outline,
    success => Icons.check_circle_outline,
    warning => Icons.warning_amber_rounded,
    error => Icons.error_outline,
  };
}

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.title,
    this.message,
    this.tone = StatusTone.info,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
  final StatusTone tone;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(AppSizes.inputRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? tone.icon, size: 21, color: tone.foreground),
          const SizedBox(width: AppSizes.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextFontStyle.bodyStrong.copyWith(
                    color: tone.foreground,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    message!,
                    style: TextFontStyle.caption.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: tone.foreground,
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(actionLabel!),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
