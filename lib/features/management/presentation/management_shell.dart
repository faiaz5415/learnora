import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/role_workspace.dart';
import '../../shared_account/presentation/account_more_screen.dart';
import '../../../helpers/di.dart';
import '../bloc/management_cubits.dart';
import '../model/remote_management.dart';
import '../repository/management_repository.dart';
import 'live_management_dashboard.dart';
import 'live_managed_courses_screen.dart';
import 'live_media_library_screen.dart';
import 'assessment_queue_screen.dart';
import '../../admin/presentation/live_admin_user_directory_screen.dart';
import '../../admin/repository/admin_user_repository.dart';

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
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            lazy: false,
            create: (_) =>
                ManagementDashboardCubit(locator<ManagementRepository>())
                  ..refresh(),
          ),
          if (admin)
            BlocProvider(
              create: (_) => ManagementListCubit<AuthUser>(
                (page, query, filter) => locator<AdminUserRepository>().list(
                  user,
                  page,
                  query,
                  filter,
                ),
              )..refresh(),
            ),
          BlocProvider(
            lazy: false,
            create: (_) => ManagementListCubit<ManagedCourseData>(
              (page, query, filter) => locator<ManagementRepository>().courses(
                user,
                page,
                query: query,
                status: filter,
              ),
            )..refresh(),
          ),
        ],
        child: RoleWorkspace(
          role: user.role,
          pages: [
            LiveManagementDashboard(user: user),
            if (admin)
              LiveAdminUserDirectoryScreen(actor: user)
            else
              LiveManagedCoursesScreen(actor: user),
            if (admin)
              LiveManagedCoursesScreen(actor: user)
            else
              AssessmentQueueScreen(actor: user),
            _ManagementMore(user: user),
          ],
        ),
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
          subtitle: 'Create an account and assign a role',
          icon: Icons.person_add_outlined,
          onTap: () => openAdminUserCreator(context, user),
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
          onTap: () => openCourseCreator(context, user),
        ),
        AccountAction(
          title: 'Media library',
          subtitle: 'Manage teaching uploads',
          icon: Icons.video_library_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => LiveMediaLibraryScreen(role: user.role),
            ),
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
