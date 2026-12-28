import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../constants/app_sizes.dart';
import '../../../helpers/di.dart';
import '../../auth/bloc/account_action_cubit.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/model/auth_session.dart';
import '../../auth/presentation/widgets/account_action_error.dart';
import '../../auth/presentation/widgets/auth_notice.dart';
import '../../auth/presentation/widgets/auth_validators.dart';
import '../repository/profile_repository.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.user});
  final AuthUser user;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _actions = AccountActionCubit();
  late final TextEditingController _name;
  late final TextEditingController _email;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.user.name);
    _email = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _actions.close();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (_actions.state.isLoading || _form.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    final bloc = context.read<AuthBloc>();
    final name = _name.text.trim();
    _actions.execute(() async {
      await locator<ProfileRepository>().updateName(name, widget.user.id);
      if (!bloc.isClosed) bloc.add(const AuthProfileUpdated());
    });
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<AccountActionCubit, AccountActionState>(
        bloc: _actions,
        listener: (context, state) {
          if (state.status != AccountActionStatus.success) return;
          _saved = true;
          showAuthNotice(context, 'Profile updated.');
          Navigator.of(context).pop(true);
        },
        builder: (context, state) => UnsavedDraftGuard(
          isDirty: () => !_saved && _name.text.trim() != widget.user.name,
          changes: _name,
          child: Scaffold(
            appBar: AppBar(title: const Text('Edit profile')),
            body: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(AppSizes.screenPadding),
                children: [
                  CustomTextField(
                    label: 'Full name',
                    controller: _name,
                    enabled: !state.isLoading,
                    validator: AuthValidators.name,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  CustomTextField(
                    label: 'Email address',
                    controller: _email,
                    enabled: false,
                  ),
                  const SizedBox(height: AppSizes.lg),
                  AccountActionError(error: state.error),
                  CustomButton(
                    title: 'Save changes',
                    onPressed: _submit,
                    isLoading: state.isLoading,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
