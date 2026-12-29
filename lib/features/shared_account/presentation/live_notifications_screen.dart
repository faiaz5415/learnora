import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';
import '../bloc/notification_badge_cubit.dart';
import '../bloc/notifications_cubit.dart';

class LiveNotificationsScreen extends StatelessWidget {
  const LiveNotificationsScreen({super.key, required this.role});
  final AppRole role;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NotificationsCubit(locator(), locator(), locator())..start(),
    child: BlocConsumer<NotificationsCubit, int>(
      listener: (context, _) {
        final cubit = context.read<NotificationsCubit>();
        if (cubit.notice case final notice?) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(notice)));
          cubit.clearNotice();
        }
      },
      builder: (context, _) {
        final cubit = context.read<NotificationsCubit>();
        final items = cubit.items;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              TextButton(
                onPressed: cubit.loading || cubit.marking
                    ? null
                    : cubit.markAllRead,
                child: const Text('Mark all read'),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.screenPadding,
                  vertical: AppSizes.sm,
                ),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: !cubit.unreadOnly,
                      onSelected: cubit.loading || cubit.marking
                          ? null
                          : (_) => cubit.filter(false),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    ChoiceChip(
                      label: const Text('Unread'),
                      selected: cubit.unreadOnly,
                      onSelected: cubit.loading || cubit.marking
                          ? null
                          : (_) => cubit.filter(true),
                    ),
                    const Spacer(),
                    BlocBuilder<NotificationBadgeCubit, int?>(
                      bloc: cubit.badge,
                      builder: (context, count) =>
                          Text(count == null ? '' : '$count unread'),
                    ),
                  ],
                ),
              ),
              if (cubit.loading || cubit.marking)
                const LinearProgressIndicator(),
              if (cubit.error case final error?)
                Padding(
                  padding: const EdgeInsets.all(AppSizes.md),
                  child: StatusBanner(
                    title: error,
                    tone: StatusTone.error,
                    actionLabel: 'Retry',
                    onAction: cubit.refresh,
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: cubit.refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSizes.screenPadding),
                    itemCount: items.isEmpty
                        ? 1
                        : items.length + (cubit.hasNext ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (items.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 70),
                          child: Center(
                            child: Text(
                              cubit.loading
                                  ? 'Loading notifications...'
                                  : cubit.error != null
                                  ? 'Unable to load notifications.'
                                  : cubit.unreadOnly
                                  ? 'You are all caught up.'
                                  : 'No notifications yet.',
                            ),
                          ),
                        );
                      }
                      if (index == items.length) {
                        return TextButton(
                          onPressed: cubit.loading || cubit.marking
                              ? null
                              : cubit.loadMore,
                          child: const Text('Load more'),
                        );
                      }
                      final item = items[index];
                      final date = item.createdAt.toLocal();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.sm),
                        child: AppCard(
                          onTap: item.unread && !cubit.marking && !cubit.loading
                              ? () => cubit.markRead(item)
                              : null,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    RoleNavigationConfig.softAccent(role),
                                child: Icon(
                                  item.unread
                                      ? Icons.notifications_active_outlined
                                      : Icons.notifications_none,
                                  color: RoleNavigationConfig.accent(role),
                                ),
                              ),
                              const SizedBox(width: AppSizes.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: AppSizes.xs),
                                    Text(item.body),
                                    const SizedBox(height: AppSizes.xs),
                                    Text(
                                      '${MaterialLocalizations.of(context).formatShortDate(date)}  ${TimeOfDay.fromDateTime(date).format(context)}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    if (item.unread)
                                      Text(
                                        'Tap to mark as read',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              if (item.unread)
                                Icon(
                                  Icons.circle,
                                  size: 9,
                                  color: RoleNavigationConfig.accent(role),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
