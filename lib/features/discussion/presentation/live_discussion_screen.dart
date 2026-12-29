import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../constants/app_sizes.dart';
import '../../../helpers/di.dart';
import '../../../networks/realtime/realtime_service.dart';
import '../../auth/data/session_store.dart';
import '../bloc/discussion_cubit.dart';
import '../model/course_message.dart';

class LiveDiscussionScreen extends StatefulWidget {
  const LiveDiscussionScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });
  final String courseId, courseTitle;
  @override
  State<LiveDiscussionScreen> createState() => _LiveDiscussionScreenState();
}

class _LiveDiscussionScreenState extends State<LiveDiscussionScreen> {
  final _composer = TextEditingController();
  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _delete(DiscussionCubit cubit, CourseMessage message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text(
          'This message will be removed from the discussion.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await cubit.delete(message);
  }

  @override
  Widget build(BuildContext context) {
    final user = locator<SessionStore>().current?.user;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to join the discussion.')),
      );
    }
    return BlocProvider(
      create: (_) =>
          DiscussionCubit(locator(), locator(), widget.courseId, user.id)
            ..start(),
      child: BlocConsumer<DiscussionCubit, int>(
        listener: (context, _) {
          final cubit = context.read<DiscussionCubit>();
          if (cubit.confirmedBody == _composer.text.trim()) _composer.clear();
          if (cubit.notice case final notice?) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(notice)));
          }
          cubit.clearNotice();
        },
        builder: (context, _) {
          final cubit = context.read<DiscussionCubit>();
          final messages = cubit.messages;
          return UnsavedDraftGuard(
            isDirty: () => _composer.text.trim().isNotEmpty,
            changes: _composer,
            child: Scaffold(
              appBar: AppBar(
                title: const Text('Course discussion'),
                actions: [
                  IconButton(
                    tooltip: 'Refresh messages',
                    onPressed: cubit.loading ? null : cubit.refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              body: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.courseTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(switch (cubit.realtime.phase) {
                          SocketPhase.ready => 'Live updates connected',
                          SocketPhase.connecting =>
                            'Connecting live updates...',
                          SocketPhase.offline =>
                            'Live updates unavailable. Refresh to check messages.',
                        }, style: Theme.of(context).textTheme.bodySmall),
                        if (cubit.error case final error?)
                          StatusBanner(
                            title: error,
                            tone: StatusTone.error,
                            actionLabel: 'Retry',
                            onAction: cubit.refresh,
                          ),
                      ],
                    ),
                  ),
                  if (cubit.loading) const LinearProgressIndicator(),
                  Expanded(
                    child: messages.isEmpty
                        ? Center(
                            child: Text(
                              cubit.loading
                                  ? 'Loading messages...'
                                  : cubit.error != null
                                  ? 'Unable to load discussion.'
                                  : 'Start the conversation.',
                            ),
                          )
                        : ListView.builder(
                            reverse: true,
                            padding: const EdgeInsets.all(AppSizes.md),
                            itemCount:
                                messages.length + (cubit.hasMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == messages.length) {
                                return TextButton(
                                  onPressed: cubit.loading
                                      ? null
                                      : cubit.loadOlder,
                                  child: const Text('Load older messages'),
                                );
                              }
                              final message = messages[index];
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSizes.sm,
                                ),
                                child: AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              message.userId == user.id
                                                  ? 'You'
                                                  : message.userName,
                                              style: Theme.of(
                                                context,
                                              ).textTheme.titleSmall,
                                            ),
                                          ),
                                          Text(
                                            TimeOfDay.fromDateTime(
                                              message.createdAt.toLocal(),
                                            ).format(context),
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall,
                                          ),
                                          if (message.userId == user.id)
                                            IconButton(
                                              tooltip: 'Delete message',
                                              onPressed: cubit.sending
                                                  ? null
                                                  : () =>
                                                        _delete(cubit, message),
                                              icon: const Icon(
                                                Icons.delete_outline,
                                              ),
                                            ),
                                        ],
                                      ),
                                      SelectableText(message.body),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  if (cubit.typingName case final name?)
                    Padding(
                      padding: const EdgeInsets.all(AppSizes.sm),
                      child: Text('$name is typing...'),
                    ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _composer,
                              enabled: !cubit.sending,
                              minLines: 1,
                              maxLines: 4,
                              onChanged: (_) => cubit.typing(),
                              decoration: const InputDecoration(
                                hintText: 'Write a message...',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          IconButton.filled(
                            tooltip: 'Send message',
                            onPressed: cubit.sending
                                ? null
                                : () => cubit.send(_composer.text),
                            icon: cubit.sending
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
