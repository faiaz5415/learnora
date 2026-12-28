import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../helpers/di.dart';
import '../../auth/bloc/account_action_cubit.dart';
import '../../auth/presentation/widgets/account_action_error.dart';
import '../../auth/presentation/widgets/auth_notice.dart';
import '../../auth/presentation/widgets/auth_password_field.dart';
import '../../auth/presentation/widgets/auth_scaffold.dart';
import '../../auth/presentation/widgets/auth_validators.dart';
import '../repository/profile_repository.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.userId});
  final String userId;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _actions = AccountActionCubit();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _actions.close();
    _current.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    if (_actions.state.isLoading || _form.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    _actions.execute(
      () => locator<ProfileRepository>().changePassword(
        widget.userId,
        _current.text,
        _password.text,
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AccountActionCubit, AccountActionState>(
    bloc: _actions,
    listener: (context, state) {
      if (state.status != AccountActionStatus.success) return;
      showAuthNotice(
        context,
        'Password changed. Other devices have been signed out.',
      );
      Navigator.of(context).pop();
    },
    builder: (context, state) => PopScope(
      canPop: !state.isLoading,
      child: AuthScaffold(
        title: 'Change password',
        child: AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StatusBanner(
                  title: 'Keep your account secure',
                  message:
                      'Changing your password signs out your other devices.',
                ),
                const SizedBox(height: AppSizes.xl),
                AuthPasswordField(
                  label: 'Current password',
                  controller: _current,
                  enabled: !state.isLoading,
                  validator: AuthValidators.password,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSizes.lg),
                AuthPasswordField(
                  label: 'New password',
                  controller: _password,
                  enabled: !state.isLoading,
                  isNewPassword: true,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final error = AuthValidators.newPassword(value);
                    if (error != null) return error;
                    return value == _current.text
                        ? 'Choose a different password.'
                        : null;
                  },
                ),
                const SizedBox(height: AppSizes.lg),
                AuthPasswordField(
                  label: 'Confirm new password',
                  controller: _confirmation,
                  enabled: !state.isLoading,
                  isNewPassword: true,
                  validator: (value) =>
                      AuthValidators.confirmation(value, _password.text),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: AppSizes.xl),
                AccountActionError(error: state.error),
                CustomButton(
                  title: 'Update password',
                  onPressed: _submit,
                  isLoading: state.isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
