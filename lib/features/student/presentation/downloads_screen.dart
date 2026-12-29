import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/media_downloads_cubit.dart';
import '../model/course_page.dart';
import '../model/saved_media.dart';
import '../repository/course_repository.dart';
import '../repository/learning_local_repository.dart';
import '../repository/media_download_repository.dart';
import 'live_lesson_screen.dart';
import 'widgets/lesson_download_action.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<MediaDownloadRepository>()) {
      return const WorkspacePage(
        children: [
          WorkspaceHeader(title: 'Downloads'),
          StateView(
            title: 'No saved lessons',
            message: 'Downloaded lessons appear here.',
            icon: Icons.download_outlined,
          ),
        ],
      );
    }
    return BlocProvider(
      create: (_) => MediaDownloadsCubit(
        locator<MediaDownloadRepository>(),
        local: locator.isRegistered<LearningLocalRepository>()
            ? locator<LearningLocalRepository>()
            : null,
      )..load(),
      child: BlocListener<RoleNavigationCubit, int>(
        listener: (context, index) {
          if (context.read<RoleNavigationCubit>().destinations[index] ==
              RoleDestination.downloads) {
            context.read<MediaDownloadsCubit>().load();
          }
        },
        child: const _DownloadsContent(),
      ),
    );
  }
}

class _DownloadsContent extends StatelessWidget {
  const _DownloadsContent();

  Future<void> _open(
    BuildContext context,
    CourseLesson lesson,
    String courseTitle,
  ) async {
    final repository = context.read<CourseRepository>();
    final cubit = context.read<MediaDownloadsCubit>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => LiveLessonScreen(
          courseTitle: courseTitle,
          enrolled: true,
          lesson: lesson,
          repository: repository,
          openSaved: true,
        ),
      ),
    );
    if (!cubit.isClosed) await cubit.load();
  }

  Future<void> _remove(
    BuildContext context,
    String lessonId,
    String title, {
    bool article = false,
  }) async {
    final cubit = context.read<MediaDownloadsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove download?'),
        content: Text(
          'Remove $title from this device? Your learning progress is retained.',
        ),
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
    );
    if (confirmed == true && !cubit.isClosed) {
      await cubit.remove(lessonId, article: article);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<MediaDownloadsCubit, MediaDownloadsState>(
    builder: (context, state) {
      final cubit = context.read<MediaDownloadsCubit>();
      final task = state.task;
      return WorkspacePage(
        onRefresh: cubit.load,
        children: [
          const WorkspaceHeader(title: 'Downloads'),
          const SizedBox(height: AppSizes.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Offline storage', style: TextFontStyle.sectionTitle),
                const SizedBox(height: AppSizes.sm),
                Text(
                  '${(state.bytes / (1024 * 1024)).toStringAsFixed(1)} MB of 512 MB',
                  style: TextFontStyle.bodyStrong,
                ),
                const SizedBox(height: AppSizes.sm),
                LinearProgressIndicator(
                  value: (state.bytes / MediaDownloadRepository.maxTotalBytes)
                      .clamp(0.0, 1.0)
                      .toDouble(),
                ),
                const SizedBox(height: AppSizes.sm),
                Text(
                  'Saved lessons are available for up to 24 hours while signed in.',
                  style: TextFontStyle.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.md),
          if (task != null && task.phase != MediaDownloadPhase.saved) ...[
            DownloadTransferCard(
              task: task,
              onCancel: cubit.cancel,
              onRetry: task.busy
                  ? null
                  : () => cubit.download(
                      task.lessonId,
                      task.courseTitle,
                      task.title,
                    ),
            ),
            const SizedBox(height: AppSizes.md),
          ],
          if (state.error != null)
            StatusBanner(
              title: state.error!,
              tone: StatusTone.error,
              actionLabel: 'Retry',
              onAction: cubit.load,
            ),
          if (state.loading)
            const Center(child: CircularProgressIndicator())
          else if (state.items.isEmpty && state.articles.isEmpty)
            const StateView(
              title: 'No saved lessons',
              message:
                  'Open an enrolled lesson and download its video or audio to learn offline. Reading lessons are saved when opened.',
              icon: Icons.download_outlined,
            )
          else ...[
            if (state.items.isNotEmpty) ...[
              Text('Saved media', style: TextFontStyle.sectionTitle),
              const SizedBox(height: AppSizes.sm),
              for (final item in state.items) ...[
                AppCard(
                  onTap: () => _open(context, item.lesson, item.courseTitle),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      item.isAudio
                          ? Icons.headphones
                          : Icons.play_circle_outline,
                    ),
                    title: Text(item.lesson.title),
                    subtitle: Text('${item.courseTitle} - ${item.sizeLabel}'),
                    trailing: IconButton(
                      tooltip: 'Remove downloaded lesson',
                      onPressed: () =>
                          _remove(context, item.lesson.id, item.lesson.title),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
              ],
            ],
            if (state.articles.isNotEmpty) ...[
              Text('Saved reading lessons', style: TextFontStyle.sectionTitle),
              const SizedBox(height: AppSizes.sm),
              for (final row in state.articles) ...[
                AppCard(
                  onTap: () => _open(
                    context,
                    CourseLesson.fromJson(row),
                    row['courseTitle'] as String,
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.article_outlined),
                    title: Text(row['title'] as String),
                    subtitle: Text(row['courseTitle'] as String),
                    trailing: IconButton(
                      tooltip: 'Remove saved article',
                      onPressed: () => _remove(
                        context,
                        row['id'] as String,
                        row['title'] as String,
                        article: true,
                      ),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
              ],
            ],
          ],
        ],
      );
    },
  );
}
