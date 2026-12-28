import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../model/auth_session.dart';
import 'login_screen.dart';

class RoleGate extends StatelessWidget {
  const RoleGate({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthState>(
    builder: (context, state) {
      if (state.user != null && state.status == AuthStatus.authenticated) {
        return _RoleFoundation(user: state.user!);
      }
      if (state.status == AuthStatus.initial ||
          state.status == AuthStatus.restoring) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return const LoginScreen();
    },
  );
}

/// A temporary shell; protected data and actions still require API authorization.
class _RoleFoundation extends StatelessWidget {
  const _RoleFoundation({required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final destination = switch (user.role) {
      AppRole.student => 'Student',
      AppRole.instructor => 'Instructor',
      AppRole.admin => 'Admin',
    };
    return Scaffold(
      appBar: AppBar(title: Text('$destination workspace')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Hello, ${user.name}'),
              const SizedBox(height: 8),
              const Text(
                'Foundation role route. Dashboard integration is next.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () =>
                    context.read<AuthBloc>().add(const AuthLogoutRequested()),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
