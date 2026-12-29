import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../common_widgets/custom_button.dart';
import '../../../../common_widgets/skeleton_card.dart';
import '../../../../common_widgets/state_view.dart';
import '../../../../common_widgets/status_banner.dart';
import '../../bloc/activity_list_cubit.dart';
import 'student_detail_page.dart';

class ActivityListBody<T> extends StatelessWidget {
  const ActivityListBody({
    super.key,
    required this.title,
    required this.emptyMessage,
    required this.icon,
    required this.itemBuilder,
    this.header,
    this.bottomBuilder,
  });
  final String title, emptyMessage;
  final IconData icon;
  final Widget Function(BuildContext, T, bool busy) itemBuilder;
  final Widget? header;
  final Widget? Function(BuildContext, ActivityListState<T>)? bottomBuilder;

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ActivityListCubit<T>, ActivityListState<T>>(
    listenWhen: (_, state) => state.notice != null,
    listener: (context, state) => ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(state.notice!))),
    builder: (context, state) {
      final cubit = context.read<ActivityListCubit<T>>();
      return StudentDetailPage(
        title: title,
        showSample: false,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.busy ? null : () => cubit.load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: bottomBuilder?.call(context, state),
        children: [
          if (header != null) header!,
          if (state.cached)
            StatusBanner(
              title: 'Offline - saved data',
              message:
                  'Showing the last synced information. Reconnect to make changes.',
              tone: StatusTone.warning,
              actionLabel: 'Retry',
              onAction: () => cubit.load(),
            ),
          if (state.error != null)
            StatusBanner(
              title: state.error!,
              tone: StatusTone.error,
              actionLabel: 'Retry',
              onAction: () => cubit.load(),
            ),
          if (state.busy && state.items.isEmpty)
            const SkeletonCard(semanticLabel: 'Loading'),
          if (!state.busy && state.items.isEmpty && state.error == null)
            StateView(
              title: 'Nothing here yet',
              message: emptyMessage,
              icon: icon,
            ),
          for (final item in state.items)
            itemBuilder(context, item, state.busy || state.cached),
          if (state.hasNext)
            CustomButton(
              title: 'Load more',
              onPressed: state.busy ? null : () => cubit.load(more: true),
              isLoading: state.busy,
              variant: CustomButtonVariant.secondary,
            ),
        ],
      );
    },
  );
}

Future<bool> confirmActivityDelete(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: const Text('This will remove it from your account.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    ) ==
    true;
