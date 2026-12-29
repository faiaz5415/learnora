import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../helpers/di.dart';
import '../repository/notification_repository.dart';
import 'live_notifications_screen.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';

class _ReadNotificationsCubit extends Cubit<Set<int>> {
  _ReadNotificationsCubit() : super(const {});
  void read(int index) => emit({...state, index});
  void readAll(int count) =>
      emit(Set<int>.from(List.generate(count, (index) => index)));
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.role = AppRole.student});
  final AppRole role;

  static const _studentNotifications = [
    (
      'Assignment graded',
      'Build a profile screen: feedback is available.',
      '12 min ago',
      Icons.assignment_turned_in_outlined,
    ),
    (
      'Quiz result ready',
      'IP addressing quiz: 8 of 10.',
      '1 hour ago',
      Icons.quiz_outlined,
    ),
    (
      'New discussion reply',
      'Your course instructor replied.',
      '3 hours ago',
      Icons.chat_bubble_outline,
    ),
    (
      'Course update',
      'A new learning resource is available.',
      'Yesterday',
      Icons.menu_book_outlined,
    ),
  ];

  static const _instructorNotifications = [
    (
      'New submission',
      'An assignment has been submitted.',
      '12 min ago',
      Icons.assignment_outlined,
    ),
    (
      'Discussion question',
      'A learner posted a course question.',
      '1 hour ago',
      Icons.chat_bubble_outline,
    ),
    (
      'New enrollment',
      'A learner joined your course.',
      'Yesterday',
      Icons.school_outlined,
    ),
  ];

  static const _adminNotifications = [
    (
      'New instructor account',
      'Example instructor account created for review.',
      '40 min ago',
      Icons.person_add_outlined,
    ),
    (
      'Course published',
      'A course is now visible in the catalog.',
      '40 min ago',
      Icons.menu_book_outlined,
    ),
    (
      'Grading backlog',
      'Submissions are waiting for review.',
      '2 hours ago',
      Icons.assignment_outlined,
    ),
    (
      'Payment confirmed',
      'Example order status update.',
      'Yesterday',
      Icons.payments_outlined,
    ),
  ];

  List<(String, String, String, IconData)> get _notifications => switch (role) {
    AppRole.student => _studentNotifications,
    AppRole.instructor => _instructorNotifications,
    AppRole.admin => _adminNotifications,
  };

  @override
  Widget build(BuildContext context) =>
      locator.isRegistered<NotificationRepository>()
      ? LiveNotificationsScreen(role: role)
      : BlocProvider(
          create: (_) => _ReadNotificationsCubit(),
          child: BlocBuilder<_ReadNotificationsCubit, Set<int>>(
            builder: (context, read) => Scaffold(
              appBar: AppBar(
                title: const Text('Notifications'),
                actions: [
                  TextButton(
                    onPressed: read.length == _notifications.length
                        ? null
                        : () => context.read<_ReadNotificationsCubit>().readAll(
                            _notifications.length,
                          ),
                    child: const Text('Mark all read'),
                  ),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.all(AppSizes.screenPadding),
                children: [
                  const SampleDataLabel(),
                  const SizedBox(height: AppSizes.md),
                  Text(
                    '${_notifications.length - read.length} unread',
                    style: TextFontStyle.caption,
                  ),
                  const SizedBox(height: AppSizes.md),
                  for (var i = 0; i < _notifications.length; i++) ...[
                    AppCard(
                      onTap: () =>
                          context.read<_ReadNotificationsCubit>().read(i),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: read.contains(i)
                                ? AppColors.background
                                : RoleNavigationConfig.softAccent(role),
                            child: Icon(
                              _notifications[i].$4,
                              color: RoleNavigationConfig.accent(role),
                            ),
                          ),
                          const SizedBox(width: AppSizes.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _notifications[i].$1,
                                  style: TextFontStyle.cardTitle,
                                ),
                                const SizedBox(height: AppSizes.xs),
                                Text(
                                  _notifications[i].$2,
                                  style: TextFontStyle.body,
                                ),
                                const SizedBox(height: AppSizes.xs),
                                Text(
                                  _notifications[i].$3,
                                  style: TextFontStyle.caption,
                                ),
                              ],
                            ),
                          ),
                          if (!read.contains(i))
                            Icon(
                              Icons.circle,
                              size: 9,
                              color: RoleNavigationConfig.accent(role),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                  ],
                ],
              ),
            ),
          ),
        );
}
