import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../helpers/di.dart';
import '../../../shared_account/bloc/notification_badge_cubit.dart';

import '../../../../common_widgets/app_svg.dart';
import '../../../../constants/app_assets.dart';
import '../../../../constants/app_colors.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../../auth/model/auth_session.dart';
import '../../model/role_destination.dart';

class WorkspaceHeader extends StatelessWidget {
  const WorkspaceHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.user,
    this.onNotifications,
  });
  final String title;
  final String? subtitle;
  final AuthUser? user;
  final VoidCallback? onNotifications;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      if (user case final account?) ...[
        UserAvatar(user: account),
        const SizedBox(width: AppSizes.md),
      ],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (subtitle != null) ...[
              Text(subtitle!, style: TextFontStyle.caption),
              const SizedBox(height: 2),
            ],
            Semantics(
              header: true,
              child: Text(title, style: TextFontStyle.headline),
            ),
          ],
        ),
      ),
      if (onNotifications != null)
        IconButton(
          tooltip: 'Notifications',
          onPressed: onNotifications,
          icon: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const _NotificationIcon(),
          ),
        ),
    ],
  );
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.radius = 23});
  final AuthUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final parts = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final initials = parts.isEmpty
        ? '?'
        : parts
              .take(2)
              .map((part) => String.fromCharCodes(part.runes.take(1)))
              .join()
              .toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: RoleNavigationConfig.softAccent(user.role),
      foregroundColor: RoleNavigationConfig.accent(user.role),
      child: Text(
        initials,
        style: TextFontStyle.cardTitle.copyWith(
          color: RoleNavigationConfig.accent(user.role),
        ),
      ),
    );
  }
}

class _NotificationIcon extends StatelessWidget {
  const _NotificationIcon();
  @override
  Widget build(BuildContext context) {
    final icon = AppSvg(
      asset: AppAssets.icon('bell'),
      size: 22,
      color: AppColors.textPrimary,
    );
    if (!locator.isRegistered<NotificationBadgeCubit>()) return icon;
    return BlocBuilder<NotificationBadgeCubit, int?>(
      bloc: locator<NotificationBadgeCubit>(),
      builder: (context, count) => Badge.count(
        count: count ?? 0,
        isLabelVisible: (count ?? 0) > 0,
        child: icon,
      ),
    );
  }
}
