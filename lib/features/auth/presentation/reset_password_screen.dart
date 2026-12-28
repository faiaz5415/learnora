import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_notice.dart';
import 'widgets/auth_password_field.dart';
import 'widgets/auth_scaffold.dart';
import 'widgets/auth_validators.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.email,
    this.codeSent = false,
    this.onResend,
    this.onSubmit,
  });

  final String email;

  /// True only after a successful reset-code request confirmed by the server.
  final bool codeSent;
  final VoidCallback? onResend;
  final void Function(String code, String newPassword)? onSubmit;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    if (widget.onSubmit case final handler?) {
      handler(_code.text, _password.text);
    } else {
      showAuthNotice(context, 'Password reset is not connected yet.');
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Reset password',
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthHeader(
            title: 'Enter your reset code',
            subtitle: widget.codeSent
                ? 'Enter the 6-digit code sent to ${widget.email}.'
                : 'Enter the 6-digit reset code for ${widget.email}.',
            icon: Icons.password_outlined,
          ),
          const SizedBox(height: AppSizes.xxl),
          CustomTextField(
            label: 'Reset code',
            hint: '000000',
            controller: _code,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            autofillHints: const [AutofillHints.oneTimeCode],
            validator: AuthValidators.resetCode,
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed:
                  widget.onResend ??
                  () => showAuthNotice(
                    context,
                    'Code delivery is not connected yet.',
                  ),
              child: const Text('Resend code'),
            ),
          ),
          AuthPasswordField(
            label: 'New password',
            controller: _password,
            isNewPassword: true,
            validator: AuthValidators.newPassword,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSizes.lg),
          const StatusBanner(
            title: 'Code not working?',
            message:
                'Check your email address and request a new code if needed.',
            tone: StatusTone.warning,
          ),
          const SizedBox(height: AppSizes.xl),
          CustomButton(title: 'Reset password', onPressed: _submit),
          const SizedBox(height: AppSizes.md),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Go back'),
          ),
        ],
      ),
    ),
  );
}
