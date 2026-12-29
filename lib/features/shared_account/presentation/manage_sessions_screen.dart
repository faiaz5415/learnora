import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/presentation/widgets/account_action_error.dart';
import '../../auth/presentation/widgets/auth_notice.dart';
import '../bloc/sessions_cubit.dart';
import '../model/account_session.dart';
import '../repository/session_management_repository.dart';

class ManageSessionsScreen extends StatelessWidget {
  const ManageSessionsScreen({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        SessionsCubit(locator<SessionManagementRepository>(), userId)..load(),
    child: const _SessionsView(),
  );
}

class _SessionsView extends StatelessWidget {
  const _SessionsView();

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Sign out'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _revoke(BuildContext context, AccountSession device) async {
    final cubit = context.read<SessionsCubit>();
    if (await _confirm(
          context,
          'Sign out ${device.displayName}?',
          device.isCurrent
              ? 'You will return to the sign-in screen.'
              : 'This device will need to sign in again.',
        ) &&
        context.mounted) {
      await cubit.revoke(device);
    }
  }

  Future<void> _logoutAll(BuildContext context) async {
    final cubit = context.read<SessionsCubit>();
    if (await _confirm(
          context,
          'Sign out of all devices?',
          'Every signed-in device, including this one, will need to sign in again.',
        ) &&
        context.mounted) {
      await cubit.logoutAll();
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<SessionsCubit, SessionsState>(
    listener: (context, state) {
      if (state.notice case final notice?) showAuthNotice(context, notice);
    },
    builder: (context, state) {
      final cubit = context.read<SessionsCubit>();
      final devices = state.devices;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Signed-in devices'),
          actions: [
            IconButton(
              tooltip: 'Refresh devices',
              onPressed: state.isBusy ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              children: [
                const StatusBanner(
                  title: 'Manage your account sessions',
                  message:
                      'Sign out any device you no longer use or recognize.',
                ),
                const SizedBox(height: AppSizes.lg),
                if (state.isBusy) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: AppSizes.md),
                ],
                AccountActionError(error: state.error),
                if (devices == null && state.error != null)
                  CustomButton(title: 'Try again', onPressed: cubit.load),
                if (devices != null) ...[
                  Text('Active sessions', style: TextFontStyle.sectionTitle),
                  const SizedBox(height: AppSizes.md),
                  if (devices.isEmpty)
                    const StatusBanner(title: 'No active sessions found'),
                  for (final device in devices) ...[
                    _DeviceCard(
                      device: device,
                      onSignOut: state.isBusy
                          ? null
                          : () => _revoke(context, device),
                    ),
                    const SizedBox(height: AppSizes.md),
                  ],
                ],
                const SizedBox(height: AppSizes.lg),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                  ),
                  onPressed: state.isBusy ? null : () => _logoutAll(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out of all devices'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, required this.onSignOut});
  final AccountSession device;
  final VoidCallback? onSignOut;

  String _date(BuildContext context, DateTime date) {
    final local = date.toLocal();
    final material = MaterialLocalizations.of(context);
    final dateLabel = material.formatMediumDate(local);
    final timeLabel = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '$dateLabel, $timeLabel';
  }

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.devices_outlined),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(device.displayName, style: TextFontStyle.cardTitle),
                  if (device.isCurrent) ...[
                    const SizedBox(height: AppSizes.xs),
                    const StatusChip(
                      label: 'This device',
                      tone: StatusTone.success,
                    ),
                  ],
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    'Last active: ${_date(context, device.lastUsedAt)}',
                    style: TextFontStyle.caption,
                  ),
                  Text(
                    'Expires: ${_date(context, device.expiresAt)}',
                    style: TextFontStyle.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.sm),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: onSignOut,
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Sign out device'),
          ),
        ),
      ],
    ),
  );
}
