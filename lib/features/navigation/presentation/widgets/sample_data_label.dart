import 'package:flutter/material.dart';

import '../../../../common_widgets/status_chip.dart';
import '../../../../common_widgets/status_banner.dart';

/// Removed when real feature data replaces UI fixtures.
class SampleDataLabel extends StatelessWidget {
  const SampleDataLabel({super.key});

  @override
  Widget build(BuildContext context) => const Align(
    alignment: AlignmentDirectional.centerStart,
    child: StatusChip(label: 'Sample data', tone: StatusTone.info),
  );
}
