import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../auth/model/auth_session.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.user});
  final AuthUser user;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.user.name);
    _email = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UnsavedDraftGuard(
    isDirty: () => _name.text != widget.user.name,
    changes: _name,
    child: Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const StatusBanner(
            title: 'Profile changes not connected',
            message:
                'Your real account remains unchanged. Saving is unavailable until the profile endpoint is connected.',
          ),
          const SizedBox(height: AppSizes.lg),
          CustomTextField(
            label: 'Full name',
            controller: _name,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSizes.lg),
          CustomTextField(
            label: 'Email address',
            controller: _email,
            enabled: false,
          ),
          const SizedBox(height: AppSizes.lg),
          const CustomButton(title: 'Save changes', onPressed: null),
        ],
      ),
    ),
  );
}
