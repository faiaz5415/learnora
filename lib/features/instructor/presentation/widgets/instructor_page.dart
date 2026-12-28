import 'package:flutter/material.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../navigation/presentation/widgets/sample_data_label.dart';

class InstructorPage extends StatelessWidget {
  const InstructorPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.actions,
  });
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: AppColors.secondary,
          primaryContainer: AppColors.secondarySoft,
          onPrimaryContainer: AppColors.secondary,
        ),
      ),
      child: Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        // Small draft forms stay mounted, even when the keyboard or font scaling
        // moves fields outside the viewport. Remote rosters will be paginated.
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SampleDataLabel(),
              const SizedBox(height: AppSizes.lg),
              for (final child in children) ...[
                child,
                const SizedBox(height: AppSizes.md),
              ],
            ],
          ),
        ),
        bottomNavigationBar: bottom == null
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.lg),
                  child: bottom,
                ),
              ),
      ),
    );
  }
}
