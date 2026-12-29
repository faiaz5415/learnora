import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../management/presentation/management_shell.dart';
import '../../student/presentation/student_shell.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_state.dart';
import '../model/auth_session.dart';
import '../model/session_verification.dart';
import '../bloc/auth_event.dart';
import 'widgets/session_verification_banner.dart';
import 'widgets/auth_notice.dart';
import 'widgets/realtime_host.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class RoleGate extends StatelessWidget {
  const RoleGate({super.key});

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listenWhen: (previous, current) =>
        (current.notice != null && current.notice != previous.notice) ||
        (previous.status == AuthStatus.authenticated &&
            (current.status != AuthStatus.authenticated ||
                previous.user?.id != current.user?.id ||
                previous.user?.role != current.user?.role)),
    listener: (context, state) {
      // A detail screen must not remain above the signed-out root.
      if (state.notice == null || state.status == AuthStatus.unauthenticated) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      final notice = state.notice;
      if (notice != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) showAuthNotice(context, notice);
        });
      }
    },
    child: BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state.user != null && state.status == AuthStatus.authenticated) {
          final user = state.user!;
          final key = ValueKey('${user.id}:${user.role.name}');
          return RealtimeHost(
            key: key,
            child: switch (user.role) {
              AppRole.student => StudentShell(
                key: key,
                user: user,
                sessionNotice:
                    state.verification == SessionVerification.cachedUnverified
                    ? SessionVerificationBanner(
                        checking: state.isRechecking,
                        onRetry: () => context.read<AuthBloc>().add(
                          const AuthRecheckRequested(),
                        ),
                      )
                    : null,
              ),
              AppRole.instructor ||
              AppRole.admin => ManagementShell(key: key, user: user),
            },
          );
        }
        if (state.status == AuthStatus.initial ||
            state.status == AuthStatus.restoring) {
          return const SplashScreen();
        }
        return const LoginScreen();
      },
    ),
  );
}
