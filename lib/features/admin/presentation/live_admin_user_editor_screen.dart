import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../constants/app_sizes.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../auth/presentation/widgets/auth_password_field.dart';
import '../../auth/presentation/widgets/auth_validators.dart';
import '../../navigation/model/role_destination.dart';
import '../bloc/admin_user_cubit.dart';
import '../model/admin_models.dart';
import 'widgets/admin_page.dart';

class LiveAdminUserEditorScreen extends StatefulWidget {
  const LiveAdminUserEditorScreen({
    super.key,
    required this.actor,
    this.target,
  });
  final AuthUser actor;
  final AuthUser? target;

  @override
  State<LiveAdminUserEditorScreen> createState() =>
      _LiveAdminUserEditorScreenState();
}

class _LiveAdminUserEditorScreenState extends State<LiveAdminUserEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.target?.name);
  late final _email = TextEditingController(text: widget.target?.email);
  final _password = TextEditingController();
  late AppRole _role = widget.target?.role ?? AppRole.student;
  bool _saved = false;
  bool get _creating => widget.target == null;
  bool get _dirty =>
      !_saved &&
      (_name.text != (widget.target?.name ?? '') ||
          _email.text != (widget.target?.email ?? '') ||
          _password.text.isNotEmpty ||
          _role != (widget.target?.role ?? AppRole.student));

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(BuildContext context) async {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    final cubit = context.read<AdminUserCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_creating ? 'Create account?' : 'Save account changes?'),
        content: Text(
          _creating
              ? 'Create ${_email.text.trim()} as ${_role.name}?'
              : 'Update ${widget.target!.email}?${_role != widget.target!.role ? ' Changing role signs the user out everywhere.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await cubit.save(
      name: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      role: _role,
      target: widget.target,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.actor.role != AppRole.admin ||
        !widget.actor.isActive ||
        (!_creating &&
            !AdminActionPolicy.canManage(widget.actor, widget.target!))) {
      return const AdminPage(
        title: 'Account protected',
        sample: false,
        children: [
          StatusBanner(
            title: 'Action unavailable',
            message: 'Use Profile for your own account.',
            tone: StatusTone.warning,
          ),
        ],
      );
    }
    return BlocProvider(
      create: (_) =>
          AdminUserCubit(locator(), widget.actor, target: widget.target),
      child: BlocConsumer<AdminUserCubit, AdminUserState>(
        listener: (context, state) {
          if (state.saved) {
            _saved = true;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_creating ? 'User created.' : 'Account updated.'),
              ),
            );
            Navigator.pop(context, state.user);
          }
        },
        builder: (context, state) => UnsavedDraftGuard(
          isDirty: () => !state.busy && _dirty,
          changes: Listenable.merge([_name, _email, _password]),
          child: PopScope(
            canPop: !state.busy,
            child: AdminPage(
              title: _creating ? 'Create user' : 'Edit user',
              sample: false,
              bottom: CustomButton(
                title: _creating ? 'Create account' : 'Save changes',
                isLoading: state.busy,
                onPressed: state.busy || (!_creating && !_dirty)
                    ? null
                    : () => _submit(context),
              ),
              children: [
                if (state.error != null)
                  StatusBanner(title: state.error!, tone: StatusTone.error),
                Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomTextField(
                        label: 'Full name',
                        controller: _name,
                        enabled: !state.busy,
                        validator: AuthValidators.name,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSizes.lg),
                      CustomTextField(
                        label: 'Email',
                        controller: _email,
                        enabled: _creating && !state.busy,
                        keyboardType: TextInputType.emailAddress,
                        validator: AuthValidators.email,
                      ),
                      if (_creating) ...[
                        const SizedBox(height: AppSizes.lg),
                        AuthPasswordField(
                          label: 'Temporary password',
                          controller: _password,
                          enabled: !state.busy,
                          isNewPassword: true,
                          validator: AuthValidators.newPassword,
                        ),
                      ],
                      const SizedBox(height: AppSizes.lg),
                      DropdownButtonFormField<AppRole>(
                        initialValue: _role,
                        decoration: const InputDecoration(
                          labelText: 'Account role',
                        ),
                        isExpanded: true,
                        items: AppRole.values
                            .map(
                              (role) => DropdownMenuItem(
                                value: role,
                                child: Text(RoleNavigationConfig.label(role)),
                              ),
                            )
                            .toList(),
                        onChanged: state.busy
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _role = value);
                                }
                              },
                      ),
                      if (_role == AppRole.admin ||
                          (!_creating && _role != widget.target!.role)) ...[
                        const SizedBox(height: AppSizes.md),
                        const StatusBanner(
                          title: 'Review access carefully',
                          message:
                              'Role changes may revoke current sessions or grant management permissions.',
                          tone: StatusTone.warning,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
