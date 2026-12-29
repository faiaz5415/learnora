import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../helpers/di.dart';
import '../bloc/catalog_cubit.dart';
import '../repository/course_repository.dart';
import '../repository/learning_local_repository.dart';
import '../repository/media_download_repository.dart';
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
  const StudentShell({
    super.key,
    required this.user,
    this.sessionNotice,
    this.repository,
  });
  final AuthUser user;
  final Widget? sessionNotice;
  final CourseRepository? repository;

  @override
  Widget build(BuildContext context) {
    final courses = repository ?? locator<CourseRepository>();
    return RepositoryProvider.value(
      value: courses,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => CatalogCubit(courses)..refresh()),
          BlocProvider(create: (_) => MyCoursesCubit(courses)..refresh()),
          BlocProvider(create: (_) => FeaturedCoursesCubit(courses)..refresh()),
        ],
        child: _LearningSyncHost(
          child: RoleWorkspace(
            role: AppRole.student,
            topNotice: sessionNotice,
            pages: [
              StudentHomeScreen(user: user),
              const MyLearningScreen(),
              const ExploreScreen(),
              const DownloadsScreen(),
              _StudentMore(user: user),
            ],
          ),
        ),
      ),
    );
  }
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
        onTap: () => openLearningProgress(context),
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

/// Retries durable checkpoints on reconnect intervals and app resume.
class _LearningSyncHost extends StatefulWidget {
  const _LearningSyncHost({required this.child});
  final Widget child;
  @override
  State<_LearningSyncHost> createState() => _LearningSyncHostState();
}

class _LearningSyncHostState extends State<_LearningSyncHost>
    with WidgetsBindingObserver {
  Timer? _timer;
  LearningLocalRepository? _local;
  String? _session;
  bool _syncing = false;
  @override
  void initState() {
    super.initState();
    if (!locator.isRegistered<LearningLocalRepository>()) return;
    _local = locator<LearningLocalRepository>();
    _session = _local?.sessionId;
    if (_session == null) return;
    if (locator.isRegistered<MediaDownloadRepository>()) {
      unawaited(
        locator<MediaDownloadRepository>()
            .purgeOtherSessions(_session!)
            .catchError((Object _) {}),
      );
    }
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _sync());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  Future<void> _sync() async {
    final local = _local;
    final session = _session;
    if (!mounted ||
        _syncing ||
        local == null ||
        session == null ||
        local.sessionId != session) {
      return;
    }
    _syncing = true;
    try {
      final count = await local.pendingCount(session);
      if (count == 0) return;
      await local.flush(session);
      if (mounted &&
          local.sessionId == session &&
          await local.pendingCount(session) < count &&
          mounted) {
        await context.read<MyCoursesCubit>().refresh();
      }
    } on Object {
      // Queue remains persisted; retry later.
    } finally {
      _syncing = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_sync());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
