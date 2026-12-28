import 'package:flutter/material.dart';

import '../../../../common_widgets/custom_text_field.dart';

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.controller,
    this.label = 'Password',
    this.enabled = true,
    this.validator,
    this.onSubmitted,
    this.textInputAction = TextInputAction.done,
    this.isNewPassword = false,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final bool isNewPassword;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => CustomTextField(
    label: widget.label,
    controller: widget.controller,
    hint: widget.isNewPassword
        ? 'At least 8 characters'
        : 'Enter your password',
    prefixIcon: const Icon(Icons.lock_outline),
    obscureText: _hidden,
    enabled: widget.enabled,
    keyboardType: TextInputType.visiblePassword,
    textInputAction: widget.textInputAction,
    autofillHints: [
      widget.isNewPassword ? AutofillHints.newPassword : AutofillHints.password,
    ],
    validator: widget.validator,
    onFieldSubmitted: widget.onSubmitted,
    suffixIcon: IconButton(
      tooltip: _hidden ? 'Show password' : 'Hide password',
      onPressed: widget.enabled
          ? () => setState(() => _hidden = !_hidden)
          : null,
      icon: Icon(
        _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    ),
  );
}
