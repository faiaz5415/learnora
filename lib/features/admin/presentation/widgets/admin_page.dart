import 'package:flutter/material.dart';
import '../../../auth/model/auth_session.dart';
import '../../../navigation/presentation/widgets/role_detail_page.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.sample = true,
  });
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final bool sample;

  @override
  Widget build(BuildContext context) => RoleDetailPage(
    role: AppRole.admin,
    title: title,
    bottom: bottom,
    sample: sample,
    children: children,
  );
}
