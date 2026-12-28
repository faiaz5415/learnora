import 'package:flutter/material.dart';

import '../../../../common_widgets/app_card.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.accent,
  });
  final String value;
  final String label;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: accent, size: 22),
        const SizedBox(height: AppSizes.sm),
        Text(value, style: TextFontStyle.headline),
        const SizedBox(height: AppSizes.xs),
        Text(label, style: TextFontStyle.caption),
      ],
    ),
  );
}
