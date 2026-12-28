import 'package:flutter/material.dart';
import '../../../auth/model/auth_session.dart';
import '../../../navigation/presentation/widgets/role_detail_page.dart';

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
  Widget build(BuildContext context) => RoleDetailPage(
    role: AppRole.student,
    title: title,
    bottom: bottom,
    actions: actions,
    sample: showSample,
    children: children,
  );
}
