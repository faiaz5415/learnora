import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../model/auth_failure.dart';
import 'widgets/auth_failure_banner.dart';
import 'forgot_password_screen.dart';
import 'registration_screen.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_password_field.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_validators.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  Future<void> _openForm(BuildContext context, Widget child) async {
    final bloc = context.read<AuthBloc>();
    FocusScope.of(context).unfocus();
    bloc.add(const AuthFormFeedbackCleared());
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => child));
    if (!bloc.isClosed) bloc.add(const AuthFormFeedbackCleared());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthBloc>().state;
    final showFeedback = state.form != AuthForm.registration;
    return LoginView(
      isLoading: state.status == AuthStatus.loading,
      sessionExpired: state.requiresReauthentication,
      message: showFeedback ? state.message : null,
      failure: showFeedback ? state.failure : null,
      onSubmit: (email, password) {
        if (context.read<AuthBloc>().state.status == AuthStatus.loading) return;
        context.read<AuthBloc>().add(
          AuthLoginRequested(email: email, password: password),
        );
      },
      onRegister: () => _openForm(context, const RegistrationScreen()),
      onForgotPassword: () => _openForm(context, const ForgotPasswordScreen()),
    );
  }
}

/// Login and re-authentication form. State is provided by the auth BLoC.
class LoginView extends StatefulWidget {
  const LoginView({
    super.key,
    required this.onSubmit,
    this.onRegister,
    this.onForgotPassword,
    this.message,
    this.failure,
    this.isLoading = false,
    this.sessionExpired = false,
  });

  final void Function(String email, String password) onSubmit;
  final VoidCallback? onRegister;
  final VoidCallback? onForgotPassword;
  final String? message;
  final AuthFailureKind? failure;
  final bool isLoading;
  final bool sessionExpired;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isLoading || _form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    widget.onSubmit(_email.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    child: AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AuthHeader(
              title: widget.sessionExpired
                  ? 'Your session expired'
                  : 'Welcome back',
              subtitle: widget.sessionExpired
                  ? 'For your security, please sign in again to continue.'
                  : 'Sign in to continue learning where you left off.',
              icon: widget.sessionExpired ? Icons.lock_clock_outlined : null,
            ),
            const SizedBox(height: AppSizes.xxxl),
            CustomTextField(
              label: 'Email',
              controller: _email,
              hint: 'name@example.com',
              prefixIcon: const Icon(Icons.mail_outline),
              enabled: !widget.isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: AuthValidators.email,
            ),
            const SizedBox(height: AppSizes.lg),
            AuthPasswordField(
              controller: _password,
              enabled: !widget.isLoading,
              validator: AuthValidators.password,
              onSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: widget.isLoading ? null : widget.onForgotPassword,
                child: const Text('Forgot password?'),
              ),
            ),
            if (widget.message != null) ...[
              AuthFailureBanner(
                message: widget.message!,
                failure: widget.failure,
              ),
              const SizedBox(height: AppSizes.lg),
            ],
            CustomButton(
              title: widget.sessionExpired ? 'Sign in again' : 'Sign in',
              onPressed: _submit,
              isLoading: widget.isLoading,
            ),
            if (!widget.sessionExpired && widget.onRegister != null) ...[
              const SizedBox(height: AppSizes.xl),
              Text(
                'New to Learnora?',
                style: TextFontStyle.caption,
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: widget.isLoading ? null : widget.onRegister,
                child: Text(
                  'Create a student account',
                  style: TextFontStyle.bodyStrong.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
