import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../helpers/di.dart';
import '../../../../networks/realtime/realtime_service.dart';
import '../../../shared_account/bloc/notification_badge_cubit.dart';
import '../../../shared_account/bloc/push_registration_cubit.dart';
import '../../../shared_account/presentation/live_notifications_screen.dart';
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
  StreamSubscription<bool>? _pushEvents;
  bool _openingNotifications = false;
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
      if (locator.isRegistered<PushRegistrationCubit>()) {
        final push = locator<PushRegistrationCubit>();
        _pushEvents = push.deliveries.listen((opened) {
          final session = locator<SessionStore>().current;
          if (!mounted || session?.sessionId != id) return;
          unawaited(locator<NotificationBadgeCubit>().refresh());
          if (opened && !_openingNotifications) {
            unawaited(_openNotifications(session!.user.role));
          }
        });
        push.start(id);
      }
      if (locator.isRegistered<LearningSyncService>() &&
          locator<SessionStore>().current?.user.role == AppRole.student) {
        locator<LearningSyncService>().start(id);
      }
    }
  }

  Future<void> _openNotifications(AppRole role) async {
    _openingNotifications = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => LiveNotificationsScreen(role: role)),
      );
    } finally {
      _openingNotifications = false;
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
      if (locator.isRegistered<PushRegistrationCubit>()) {
        unawaited(locator<PushRegistrationCubit>().refresh());
      }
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
    unawaited(_pushEvents?.cancel());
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
