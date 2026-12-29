import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../common_widgets/app_card.dart';
import '../../../../common_widgets/custom_button.dart';
import '../../../../common_widgets/status_banner.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../../../helpers/di.dart';
import '../../bloc/media_downloads_cubit.dart';
import '../../model/course_page.dart';
import '../../model/saved_media.dart';
import '../../repository/media_download_repository.dart';

/// Reusable action that reflects the same transfer as the Downloads tab.
class LessonDownloadAction extends StatelessWidget {
  const LessonDownloadAction({
    super.key,
    required this.lesson,
    required this.courseTitle,
  });
  final CourseLesson lesson;
  final String courseTitle;

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<MediaDownloadRepository>()) {
      return const SizedBox.shrink();
    }
    return BlocProvider(
      create: (_) =>
          MediaDownloadsCubit(locator<MediaDownloadRepository>())..load(),
      child: BlocBuilder<MediaDownloadsCubit, MediaDownloadsState>(
        builder: (context, state) {
          final cubit = context.read<MediaDownloadsCubit>();
          final task = state.task;
          if (state.error != null) {
            return StatusBanner(
              title: state.error!,
              tone: StatusTone.error,
              actionLabel: 'Retry',
              onAction: cubit.load,
            );
          }
          final exists = state.items.any((item) => item.lesson.id == lesson.id);
          if (task != null && task.lessonId == lesson.id && task.busy) {
            return DownloadTransferCard(task: task, onCancel: cubit.cancel);
          }
          if (exists) {
            return const StatusBanner(
              title: 'Downloaded',
              message: 'Available in Downloads for offline playback.',
              tone: StatusTone.success,
              icon: Icons.download_done,
            );
          }
          if (task != null &&
              task.lessonId == lesson.id &&
              (task.phase == MediaDownloadPhase.failed ||
                  task.phase == MediaDownloadPhase.cancelled)) {
            return DownloadTransferCard(
              task: task,
              onRetry: () =>
                  cubit.download(lesson.id, courseTitle, lesson.title),
            );
          }
          return CustomButton(
            title: task?.busy == true
                ? 'Another download is in progress'
                : 'Download for offline',
            icon: Icons.download_outlined,
            variant: CustomButtonVariant.secondary,
            onPressed: state.loading || task?.busy == true
                ? null
                : () => cubit.download(lesson.id, courseTitle, lesson.title),
          );
        },
      ),
    );
  }
}

class DownloadTransferCard extends StatelessWidget {
  const DownloadTransferCard({
    super.key,
    required this.task,
    this.onCancel,
    this.onRetry,
  });
  final MediaDownloadTask task;
  final VoidCallback? onCancel, onRetry;

  @override
  Widget build(BuildContext context) {
    if (!task.busy) {
      return StatusBanner(
        title: task.phase == MediaDownloadPhase.saved
            ? 'Download complete'
            : task.message ?? 'Download interrupted',
        message: task.title,
        tone: task.phase == MediaDownloadPhase.saved
            ? StatusTone.success
            : task.phase == MediaDownloadPhase.cancelled
            ? StatusTone.info
            : StatusTone.error,
        actionLabel: onRetry == null ? null : 'Retry',
        onAction: onRetry,
      );
    }
    final percent = task.fraction;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.downloading),
              const SizedBox(width: AppSizes.sm),
              Expanded(child: Text(task.title, style: TextFontStyle.cardTitle)),
              IconButton(
                tooltip: 'Cancel download',
                onPressed: onCancel,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          LinearProgressIndicator(
            value: percent,
            semanticsLabel: 'Download progress',
          ),
          const SizedBox(height: AppSizes.sm),
          Text(
            percent == null
                ? 'Downloading…'
                : '${(percent * 100).floor()}% - ${(task.received / (1024 * 1024)).toStringAsFixed(1)} MB',
            style: TextFontStyle.caption,
          ),
        ],
      ),
    );
  }
}
