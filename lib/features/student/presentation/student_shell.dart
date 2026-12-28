import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/role_workspace.dart';
import '../../shared_account/presentation/account_more_screen.dart';
import 'downloads_screen.dart';
import 'explore_screen.dart';
import 'my_learning_screen.dart';
import 'student_home_screen.dart';

class StudentShell extends StatelessWidget {
  const StudentShell({super.key, required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) => RoleWorkspace(
    role: AppRole.student,
    pages: [
      StudentHomeScreen(user: user),
      const MyLearningScreen(),
      const ExploreScreen(),
      const DownloadsScreen(),
      _StudentMore(user: user),
    ],
  );
}

class _StudentMore extends StatelessWidget {
  const _StudentMore({required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) => AccountMoreScreen(
    user: user,
    extraActions: [
      AccountAction(
        title: 'My Learning',
        subtitle: 'Enrolled courses and progress',
        icon: Icons.menu_book_outlined,
        onTap: () =>
            context.read<RoleNavigationCubit>().open(RoleDestination.learning),
      ),
      AccountAction(
        title: 'Downloads and storage',
        subtitle: 'Offline lesson management',
        icon: Icons.download_outlined,
        onTap: () =>
            context.read<RoleNavigationCubit>().open(RoleDestination.downloads),
      ),
    ],
  );
}
