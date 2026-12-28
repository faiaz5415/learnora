import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../auth/model/auth_session.dart';
import '../../auth/presentation/widgets/auth_password_field.dart';
import '../../auth/presentation/widgets/auth_validators.dart';
import '../../navigation/model/role_destination.dart';
import '../model/admin_models.dart';
import 'widgets/admin_confirmation_dialog.dart';
import 'widgets/admin_page.dart';

enum AdminUserEditorMode { create, name, role }

class AdminUserEditorScreen extends StatefulWidget {
  const AdminUserEditorScreen({
    super.key,
    required this.actor,
    required this.mode,
    this.target,
  });
  final AuthUser actor;
  final AdminUserEditorMode mode;
  final AuthUser? target;
  @override
  State<AdminUserEditorScreen> createState() => _AdminUserEditorScreenState();
}

class _AdminUserEditorScreenState extends State<AdminUserEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _email;
  final _password = TextEditingController();
  late AppRole _role;
  bool get _creating => widget.mode == AdminUserEditorMode.create;
  bool get _allowed =>
      widget.actor.role == AppRole.admin &&
      widget.actor.isActive &&
      (_creating ||
          (widget.target != null &&
              AdminActionPolicy.canManage(widget.actor, widget.target!)));
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.target?.name);
    _email = TextEditingController(text: widget.target?.email);
    _role = widget.target?.role ?? AppRole.student;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _review() {
    if (!_allowed || _form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    final target = widget.target;
    final role = RoleNavigationConfig.label(_role);
    if (_creating) {
      reviewAdminAction(
        context,
        title: 'Review new account',
        message:
            'Create ${_name.text.trim()} (${_email.text.trim()}) as $role. Credentials will not be shown or stored in this preview.',
      );
    } else if (target == null) {
      return;
    } else if (widget.mode == AdminUserEditorMode.name) {
      reviewAdminAction(
        context,
        title: 'Review name change',
        message: 'Change ${target.name} to ${_name.text.trim()}?',
      );
    } else {
      reviewAdminAction(
        context,
        title: 'Review role change',
        message:
            'Change ${target.name} from ${RoleNavigationConfig.label(target.role)} to $role? This may change which learning and management tools the account can access.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return const AdminPage(
        title: 'Account protected',
        sample: false,
        children: [
          StatusBanner(
            title: 'Action unavailable',
            message:
                'You cannot use administrator actions on your own account. Use Profile for personal changes.',
            tone: StatusTone.warning,
          ),
        ],
      );
    }
    final title = switch (widget.mode) {
      AdminUserEditorMode.create => 'Create user',
      AdminUserEditorMode.name => 'Edit name',
      AdminUserEditorMode.role => 'Change role',
    };
    return UnsavedDraftGuard(
      isDirty: () =>
          _name.text != (widget.target?.name ?? '') ||
          _email.text != (widget.target?.email ?? '') ||
          _password.text.isNotEmpty ||
          _role != (widget.target?.role ?? AppRole.student),
      changes: Listenable.merge([_name, _email, _password]),
      child: AdminPage(
        title: title,
        bottom: CustomButton(
          title: 'Review draft',
          onPressed:
              widget.mode == AdminUserEditorMode.role &&
                  _role == widget.target?.role
              ? null
              : _review,
        ),
        children: [
          const StatusBanner(
            title: 'Review-only form',
            message:
                'Use dummy values to review an account change. Nothing is created or updated until the real user API is connected.',
          ),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_creating || widget.mode == AdminUserEditorMode.name)
                  CustomTextField(
                    label: 'Full name',
                    controller: _name,
                    validator: AuthValidators.name,
                  ),
                if (_creating) ...[
                  const SizedBox(height: AppSizes.lg),
                  CustomTextField(
                    label: 'Email',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    validator: AuthValidators.email,
                  ),
                  const SizedBox(height: AppSizes.lg),
                  AuthPasswordField(
                    label: 'Temporary password',
                    controller: _password,
                    isNewPassword: true,
                    validator: AuthValidators.newPassword,
                  ),
                ],
                if (_creating || widget.mode == AdminUserEditorMode.role) ...[
                  if (_creating) const SizedBox(height: AppSizes.lg),
                  if (!_creating) ...[
                    Text('${widget.target!.name} | ${widget.target!.email}'),
                    const SizedBox(height: AppSizes.md),
                  ],
                  DropdownButtonFormField<AppRole>(
                    initialValue: _role,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Account role',
                    ),
                    items: AppRole.values
                        .map(
                          (role) => DropdownMenuItem(
                            value: role,
                            child: Text(RoleNavigationConfig.label(role)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _role = value);
                    },
                  ),
                  const SizedBox(height: AppSizes.md),
                  StatusBanner(
                    title: 'Role permissions',
                    tone: _role == AppRole.admin
                        ? StatusTone.warning
                        : StatusTone.info,
                    message: switch (_role) {
                      AppRole.student =>
                        'Learn, enroll in courses and complete assessments.',
                      AppRole.instructor =>
                        'Manage owned courses, lessons and student assessments.',
                      AppRole.admin =>
                        'Access platform-wide management and sensitive account actions. Confirm authorization before granting this role.',
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
