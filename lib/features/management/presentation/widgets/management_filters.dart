import 'package:flutter/material.dart';

class ManagementFilters extends StatelessWidget {
  const ManagementFilters({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final label in labels)
        ChoiceChip(
          label: Text(label),
          selected: label == selected,
          showCheckmark: false,
          onSelected: (_) => onSelected(label),
        ),
    ],
  );
}
