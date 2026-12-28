import 'package:flutter/material.dart';

import '../../../../constants/app_sizes.dart';

class WorkspacePage extends StatelessWidget {
  const WorkspacePage({
    super.key,
    required this.children,
    this.scrollController,
  });
  final List<Widget> children;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: ListView(
      primary: false,
      controller: scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        AppSizes.lg,
        AppSizes.screenPadding,
        AppSizes.sectionGap,
      ),
      children: children,
    ),
  );
}
