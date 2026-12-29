import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../helpers/di.dart';
import '../bloc/account_action_cubit.dart';
import '../repository/auth_repository.dart';
import 'widgets/account_action_error.dart';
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
  final _actions = AccountActionCubit();
  bool _resending = false;
  Timer? _resendTimer;
  final _resendSeconds = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    if (widget.codeSent) _startResendCooldown(60);
  }

  void _startResendCooldown(int seconds) {
    _resendTimer?.cancel();
    _resendSeconds.value = seconds;
    if (seconds <= 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _resendSeconds.value--;
      if (_resendSeconds.value <= 0) timer.cancel();
    });
  }

  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _resendTimer?.cancel();
    _resendSeconds.dispose();
    _actions.close();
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
      if (_actions.state.isLoading) return;
      _resending = false;
      _actions.execute(
        () => locator<AuthRepository>().resetPassword(
          widget.email,
          _code.text,
          _password.text,
        ),
      );
    }
  }

  void _resend() {
    if (_actions.state.isLoading || _resendSeconds.value > 0) return;
    _resending = true;
    _actions.execute(
      () => locator<AuthRepository>().requestResetCode(widget.email),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AccountActionCubit, AccountActionState>(
    bloc: _actions,
    listener: (context, state) {
      if (state.status == AccountActionStatus.failure &&
          _resending &&
          (state.error?.code == 'RATE_LIMITED' ||
              state.error?.statusCode == 429)) {
        _startResendCooldown(state.error?.retryAfterSeconds ?? 60);
      }
      if (state.status != AccountActionStatus.success) return;
      if (_resending) {
        _startResendCooldown(60);
        showAuthNotice(
          context,
          'Reset request accepted. Delivery depends on the email service.',
        );
      } else {
        showAuthNotice(
          context,
          'Password changed. Sign in with your new password.',
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    },
    builder: (context, state) => AuthScaffold(
      title: 'Reset password',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHeader(
              title: 'Enter your reset code',
              subtitle: widget.codeSent
                  ? 'If your account exists, check ${widget.email} for the 6-digit reset code.'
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
              child: ValueListenableBuilder<int>(
                valueListenable: _resendSeconds,
                builder: (context, seconds, _) => TextButton(
                  onPressed: state.isLoading || seconds > 0
                      ? null
                      : (widget.onResend ?? _resend),
                  child: Text(
                    seconds > 0 ? 'Resend in ${seconds}s' : 'Resend code',
                  ),
                ),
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
            if (state.error == null)
              const StatusBanner(
                title: 'Did not receive a code?',
                message:
                    'Check your spam folder. Codes expire in 10 minutes. Contact support if no email arrives.',
                tone: StatusTone.info,
              ),
            const SizedBox(height: AppSizes.xl),
            AccountActionError(error: state.error),
            CustomButton(
              title: 'Reset password',
              onPressed: _submit,
              isLoading: state.isLoading,
            ),
            const SizedBox(height: AppSizes.md),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Go back'),
            ),
          ],
        ),
      ),
    ),
  );
}
