import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/bloc/account_action_cubit.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/model/auth_session.dart';
import '../../auth/presentation/widgets/account_action_error.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../repository/profile_repository.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.user});
  final AuthUser user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _actions = AccountActionCubit();

  @override
  void initState() {
    super.initState();
    if (context.read<AuthBloc?>() != null) _refresh();
  }

  Future<void> _refresh() async {
    final bloc = context.read<AuthBloc?>();
    if (bloc == null) return;
    await _actions.execute(() async {
      await locator<ProfileRepository>().refreshProfile(widget.user.id);
      if (!bloc.isClosed) bloc.add(const AuthProfileUpdated());
    });
  }

  Future<void> _openEdit(AuthUser user) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(user: user)),
    );
    if (saved == true && mounted) _actions.clearFeedback();
  }

  @override
  void dispose() {
    _actions.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<AuthBloc?>()?.state.user;
    final user = current?.id == widget.user.id ? current! : widget.user;
    return BlocBuilder<AccountActionCubit, AccountActionState>(
      bloc: _actions,
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              if (state.isLoading) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: AppSizes.md),
              ],
              if (state.error != null) ...[
                const StatusBanner(
                  title: 'Showing saved profile',
                  tone: StatusTone.warning,
                ),
                const SizedBox(height: AppSizes.sm),
                AccountActionError(error: state.error),
              ],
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
                onPressed: state.isLoading ? null : () => _openEdit(user),
              ),
              const SizedBox(height: AppSizes.lg),
              const StatusBanner(
                title: 'Account permissions',
                message: 'Your role and email are managed by the server.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
