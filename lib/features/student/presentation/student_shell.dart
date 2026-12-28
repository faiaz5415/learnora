import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/role_workspace.dart';
import '../../shared_account/presentation/account_more_screen.dart';
import 'downloads_screen.dart';
import 'assessments_screen.dart';
import 'bookmarks_screen.dart';
import 'certificates_screen.dart';
import 'learning_progress_screen.dart';
import 'notes_screen.dart';
import 'order_history_screen.dart';
import 'explore_screen.dart';
import 'my_learning_screen.dart';
import 'student_home_screen.dart';

class StudentShell extends StatelessWidget {
  const StudentShell({super.key, required this.user, this.sessionNotice});
  final AuthUser user;
  final Widget? sessionNotice;

  @override
  Widget build(BuildContext context) => RoleWorkspace(
    role: AppRole.student,
    topNotice: sessionNotice,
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
        title: 'Assessments',
        subtitle: 'Quizzes and assignments',
        icon: Icons.quiz_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const AssessmentsScreen()),
        ),
      ),
      AccountAction(
        title: 'Learning progress',
        subtitle: 'Course and lesson completion',
        icon: Icons.insights_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const LearningProgressScreen()),
        ),
      ),
      AccountAction(
        title: 'My notes',
        subtitle: 'Lesson notes and timestamps',
        icon: Icons.note_alt_outlined,
        onTap: () => Navigator.of(
          context,
        ).push<void>(MaterialPageRoute(builder: (_) => const NotesScreen())),
      ),
      AccountAction(
        title: 'Wishlist',
        subtitle: 'Bookmarked courses',
        icon: Icons.bookmark_outline,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const BookmarksScreen()),
        ),
      ),
      AccountAction(
        title: 'Certificates',
        subtitle: 'Course completion certificates',
        icon: Icons.workspace_premium_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const CertificatesScreen()),
        ),
      ),
      AccountAction(
        title: 'Payment history',
        subtitle: 'Orders and payment statuses',
        icon: Icons.receipt_long_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
        ),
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
