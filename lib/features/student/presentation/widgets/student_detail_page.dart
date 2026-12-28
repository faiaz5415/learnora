import 'package:flutter/material.dart';
import '../../../../constants/app_sizes.dart';
import '../../../navigation/presentation/widgets/sample_data_label.dart';

class StudentDetailPage extends StatelessWidget {
  const StudentDetailPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.actions,
    this.showSample = true,
  });
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  final bool showSample;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        if (showSample) ...[
          const SampleDataLabel(),
          const SizedBox(height: AppSizes.lg),
        ],
        for (final child in children) ...[
          child,
          const SizedBox(height: AppSizes.md),
        ],
      ],
    ),
    bottomNavigationBar: bottom == null
        ? null
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.lg,
                AppSizes.sm,
                AppSizes.lg,
                AppSizes.lg,
              ),
              child: bottom,
            ),
          ),
  );
}
