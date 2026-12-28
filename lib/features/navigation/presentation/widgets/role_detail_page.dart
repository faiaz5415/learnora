import 'package:flutter/material.dart';
import '../../../../constants/app_sizes.dart';
import '../../../auth/model/auth_session.dart';
import '../../model/role_destination.dart';
import 'sample_data_label.dart';

/// Detail/authoring screens keep small forms mounted until the route closes.
class RoleDetailPage extends StatelessWidget {
  const RoleDetailPage({
    super.key,
    required this.role,
    required this.title,
    required this.children,
    this.bottom,
    this.actions,
    this.sample = true,
  });
  final AppRole role;
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  final bool sample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: RoleNavigationConfig.accent(role),
          primaryContainer: RoleNavigationConfig.softAccent(role),
          onPrimaryContainer: RoleNavigationConfig.accent(role),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (sample) ...[
                const SampleDataLabel(),
                const SizedBox(height: AppSizes.lg),
              ],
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
