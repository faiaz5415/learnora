import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import 'widgets/auth_failure_banner.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_password_field.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_validators.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    for (final controller in [_name, _email, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    final bloc = context.read<AuthBloc>();
    if (bloc.state.status == AuthStatus.loading) return;
    bloc.add(
      AuthRegistrationRequested(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthBloc, AuthState>(
    listener: (context, state) {
      if (state.status == AuthStatus.authenticated) {
        Navigator.of(context).pop();
      }
    },
    builder: (context, state) => PopScope(
      canPop: state.status != AuthStatus.loading,
      child: AuthScaffold(
        title: 'Create account',
        child: AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthHeader(
                  title: 'Start learning',
                  subtitle: 'Create your student account to start learning.',
                ),
                const SizedBox(height: AppSizes.xxl),
                CustomTextField(
                  label: 'Full name',
                  hint: 'Enter your name',
                  controller: _name,
                  prefixIcon: const Icon(Icons.person_outline),
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: AuthValidators.name,
                ),
                const SizedBox(height: AppSizes.lg),
                CustomTextField(
                  label: 'Email',
                  hint: 'name@example.com',
                  controller: _email,
                  prefixIcon: const Icon(Icons.mail_outline),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: AuthValidators.email,
                ),
                const SizedBox(height: AppSizes.lg),
                AuthPasswordField(
                  controller: _password,
                  isNewPassword: true,
                  textInputAction: TextInputAction.next,
                  validator: AuthValidators.newPassword,
                ),
                const SizedBox(height: AppSizes.lg),
                AuthPasswordField(
                  label: 'Confirm password',
                  controller: _confirmation,
                  isNewPassword: true,
                  validator: (value) =>
                      AuthValidators.confirmation(value, _password.text),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: AppSizes.lg),
                const StatusBanner(
                  title: 'Student accounts',
                  message:
                      'Instructor and admin accounts are managed by an administrator.',
                  tone: StatusTone.info,
                ),
                const SizedBox(height: AppSizes.xl),
                if (state.form == AuthForm.registration &&
                    state.message != null &&
                    state.status == AuthStatus.unauthenticated) ...[
                  AuthFailureBanner(
                    message: state.message!,
                    failure: state.failure,
                  ),
                  const SizedBox(height: AppSizes.md),
                ],
                CustomButton(
                  title: 'Create student account',
                  onPressed: _submit,
                  isLoading: state.status == AuthStatus.loading,
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  'Already have an account?',
                  style: TextFontStyle.caption,
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: state.status == AuthStatus.loading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Sign in'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
