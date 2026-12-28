import 'package:flutter/material.dart';
import '../../../auth/model/auth_session.dart';
import '../../../navigation/presentation/widgets/role_detail_page.dart';

class InstructorPage extends StatelessWidget {
  const InstructorPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.actions,
    this.role = AppRole.instructor,
  });
  final AppRole role;
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => RoleDetailPage(
    role: role,
    title: title,
    bottom: bottom,
    actions: actions,
    children: children,
  );
}
