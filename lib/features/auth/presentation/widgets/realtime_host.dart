import 'package:flutter/material.dart';

import '../../../../helpers/di.dart';
import '../../../../networks/realtime/realtime_service.dart';
import '../../../shared_account/bloc/notification_badge_cubit.dart';
import '../../data/session_store.dart';
import '../../model/auth_session.dart';
import '../../../student/repository/learning_sync_service.dart';

class RealtimeHost extends StatefulWidget {
  const RealtimeHost({super.key, required this.child});
  final Widget child;
  @override
  State<RealtimeHost> createState() => _RealtimeHostState();
}

class _RealtimeHostState extends State<RealtimeHost>
    with WidgetsBindingObserver {
  String? _session;
  @override
  void initState() {
    super.initState();
    if (!locator.isRegistered<RealtimeService>() ||
        !locator.isRegistered<NotificationBadgeCubit>()) {
      return;
    }
    _session = locator<SessionStore>().current?.sessionId;
    if (_session case final id?) {
      WidgetsBinding.instance.addObserver(this);
      locator<RealtimeService>().start(id);
      locator<NotificationBadgeCubit>().start(id);
      if (locator.isRegistered<LearningSyncService>() &&
          locator<SessionStore>().current?.user.role == AppRole.student) {
        locator<LearningSyncService>().start(id);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_session == null ||
        locator<SessionStore>().current?.sessionId != _session) {
      return;
    }
    if (state == AppLifecycleState.resumed) {
      locator<RealtimeService>().resume();
      locator<NotificationBadgeCubit>().resume();
      if (locator.isRegistered<LearningSyncService>()) {
        locator<LearningSyncService>().resume();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      locator<RealtimeService>().pause();
      locator<NotificationBadgeCubit>().pause();
      if (locator.isRegistered<LearningSyncService>()) {
        locator<LearningSyncService>().pause();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_session case final id?) {
      if (locator.isRegistered<LearningSyncService>()) {
        locator<LearningSyncService>().stopIfSession(id);
      }
      if (locator.isRegistered<RealtimeService>()) {
        locator<RealtimeService>().stopIfSession(id);
      }
      if (locator.isRegistered<NotificationBadgeCubit>()) {
        locator<NotificationBadgeCubit>().stopIfSession(id);
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
