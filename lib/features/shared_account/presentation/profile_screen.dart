import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/bloc/auth_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import 'edit_profile_screen.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final current = context.watch<AuthBloc?>()?.state.user;
    final user = current?.id == this.user.id ? current! : this.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          Center(child: UserAvatar(user: user, radius: 42)),
          const SizedBox(height: AppSizes.md),
          Text(
            user.name,
            style: TextFontStyle.headline,
            textAlign: TextAlign.center,
          ),
          Text(
            RoleNavigationConfig.label(user.role),
            style: TextFontStyle.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.xxl),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Full name', style: TextFontStyle.caption),
                const SizedBox(height: 4),
                Text(user.name, style: TextFontStyle.bodyStrong),
                const Divider(height: 28),
                Text('Email', style: TextFontStyle.caption),
                const SizedBox(height: 4),
                Text(user.email, style: TextFontStyle.bodyStrong),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          CustomButton(
            title: 'Edit profile',
            icon: Icons.edit_outlined,
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => EditProfileScreen(user: user)),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          const StatusBanner(
            title: 'Account permissions',
            message: 'Your role and email are managed by the server.',
          ),
        ],
      ),
    );
  }
}
