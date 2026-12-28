import 'package:flutter/material.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../constants/app_sizes.dart';
import 'reset_password_screen.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_notice.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_validators.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.onRequest});

  /// A recovery request handler, not yet connected in the actual application.
  final ValueChanged<String>? onRequest;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    final handler = widget.onRequest;
    if (handler == null) {
      showAuthNotice(context, 'Password recovery is not connected yet.');
    } else {
      handler(_email.text.trim());
    }
  }

  void _enterExistingCode() {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ResetPasswordScreen(email: email)),
    );
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Forgot password',
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeader(
            title: 'Forgot your password?',
            subtitle:
                'Enter the email associated with your account to request a reset code.',
            icon: Icons.mark_email_unread_outlined,
          ),
          const SizedBox(height: AppSizes.xxxl),
          CustomTextField(
            label: 'Email',
            hint: 'name@example.com',
            controller: _email,
            prefixIcon: const Icon(Icons.mail_outline),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: AuthValidators.email,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSizes.xl),
          CustomButton(title: 'Send reset code', onPressed: _submit),
          TextButton(
            onPressed: _enterExistingCode,
            child: const Text('I already have a reset code'),
          ),
          const SizedBox(height: AppSizes.md),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back to sign in'),
          ),
        ],
      ),
    ),
  );
}
