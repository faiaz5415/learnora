import 'package:flutter/material.dart';

import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';

class FilterChips extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSizes.sm),
            child: ChoiceChip(
              label: Text(
                item,
                style: TextFontStyle.caption.copyWith(
                  color: item == selected
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                ),
              ),
              selected: item == selected,
              onSelected: (_) => onSelected(item),
              showCheckmark: false,
              backgroundColor: AppColors.surface,
              selectedColor: AppColors.primarySoft,
              side: BorderSide(
                color: item == selected ? AppColors.primary : AppColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
      ],
    ),
  );
}
