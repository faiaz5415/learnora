import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../constants/text_font_style.dart';
import 'status_banner.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.info,
    this.icon,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(AppSizes.pillRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: AppSizes.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? tone.icon, size: 14, color: tone.foreground),
          const SizedBox(width: AppSizes.xs),
          Flexible(
            child: Text(
              label,
              style: TextFontStyle.caption.copyWith(color: tone.foreground),
            ),
          ),
        ],
      ),
    ),
  );
}
