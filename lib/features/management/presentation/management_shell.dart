import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/role_workspace.dart';
import '../../shared_account/presentation/account_more_screen.dart';
import 'management_dashboard.dart';
import '../../instructor/presentation/media_library_screen.dart';
import '../../instructor/presentation/course_editor_screen.dart';
import 'managed_courses_screen.dart';
import 'assessment_queue_screen.dart';
import '../../admin/presentation/admin_dashboard_screen.dart';
import '../../admin/presentation/admin_user_directory_screen.dart';
import '../../admin/presentation/admin_courses_screen.dart';
import '../../admin/presentation/admin_user_editor_screen.dart';

class ManagementShell extends StatelessWidget {
  const ManagementShell({super.key, required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final admin = user.role == AppRole.admin;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: RoleNavigationConfig.accent(user.role),
          primaryContainer: RoleNavigationConfig.softAccent(user.role),
          onPrimaryContainer: RoleNavigationConfig.accent(user.role),
        ),
      ),
      child: RoleWorkspace(
        role: user.role,
        pages: [
          if (admin)
            AdminDashboardScreen(user: user)
          else
            ManagementDashboard(user: user),
          if (admin)
            AdminUserDirectoryScreen(actor: user)
          else
            const ManagedCoursesScreen(admin: false),
          if (admin)
            const AdminCoursesScreen()
          else
            const AssessmentQueueScreen(),
          _ManagementMore(user: user),
        ],
      ),
    );
  }
}

class _ManagementMore extends StatelessWidget {
  const _ManagementMore({required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) => AccountMoreScreen(
    user: user,
    extraActions: [
      if (user.role == AppRole.admin) ...[
        AccountAction(
          title: 'Create user',
          subtitle: 'Review new account details',
          icon: Icons.person_add_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => AdminUserEditorScreen(
                actor: user,
                mode: AdminUserEditorMode.create,
              ),
            ),
          ),
        ),
        AccountAction(
          title: 'Users',
          subtitle: 'Account management',
          icon: Icons.people_outline,
          onTap: () =>
              context.read<RoleNavigationCubit>().open(RoleDestination.users),
        ),
      ],
      AccountAction(
        title: user.role == AppRole.admin ? 'Courses' : 'My Courses',
        subtitle: 'Course workspace',
        icon: Icons.menu_book_outlined,
        onTap: () => context.read<RoleNavigationCubit>().open(
          user.role == AppRole.admin
              ? RoleDestination.courses
              : RoleDestination.myCourses,
        ),
      ),
      if (user.role == AppRole.instructor) ...[
        AccountAction(
          title: 'Create course',
          subtitle: 'Start a course draft',
          icon: Icons.add_circle_outline,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const CourseEditorScreen()),
          ),
        ),
        AccountAction(
          title: 'Media library',
          subtitle: 'Manage teaching uploads',
          icon: Icons.video_library_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const MediaLibraryScreen()),
          ),
        ),
        AccountAction(
          title: 'Assessments',
          subtitle: 'Quiz and assignment review',
          icon: Icons.assignment_outlined,
          onTap: () => context.read<RoleNavigationCubit>().open(
            RoleDestination.assessments,
          ),
        ),
      ],
    ],
  );
}
