import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../bloc/lesson_cubit.dart';
import '../model/course_page.dart';
import '../model/lesson_progress.dart';
import '../repository/course_repository.dart';
import '../repository/learning_local_repository.dart';
import '../repository/media_download_repository.dart';
import 'widgets/lesson_download_action.dart';
import 'notes_screen.dart';
import '../repository/student_activity_repository.dart';
import 'widgets/lesson_media_player.dart';
import 'widgets/lesson_pdf_viewer.dart';

class LiveLessonScreen extends StatelessWidget {
  const LiveLessonScreen({
    super.key,
    required this.courseTitle,
    required this.enrolled,
    required this.lesson,
    required this.repository,
    this.progress,
    this.onProgressChanged,
    this.openSaved = false,
  });
  final String courseTitle;
  final bool enrolled;
  final bool openSaved;
  final CourseLesson lesson;
  final CourseRepository repository;
  final LessonProgress? progress;
  final VoidCallback? onProgressChanged;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LessonCubit(
      repository,
      lesson.id,
      enrolled: enrolled,
      openSaved: openSaved,
      downloads: locator.isRegistered<MediaDownloadRepository>()
          ? locator<MediaDownloadRepository>()
          : null,
      initialProgress: progress,
      courseTitle: courseTitle,
      onExitProgressSaved: onProgressChanged,
      local: locator.isRegistered<LearningLocalRepository>()
          ? locator<LearningLocalRepository>()
          : null,
    )..load(),
    child: BlocConsumer<LessonCubit, LessonState>(
      listenWhen: (previous, current) =>
          previous.progress?.completed != true &&
          current.progress?.completed == true,
      listener: (context, state) {
        onProgressChanged?.call();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Lesson completed.')));
      },
      builder: (context, state) {
        final cubit = context.read<LessonCubit>();
        final detail = state.lesson;
        final completed = state.progress?.completed == true;
        final article = detail?.type == 'article';
        final playback = state.playback;
        final saved = state.savedMedia;
        final pdf =
            detail?.type == 'pdf' || playback?.mimeType == 'application/pdf';
        final audio =
            detail?.type == 'audio' ||
            playback?.mimeType.startsWith('audio/') == true;
        final canNote =
            enrolled &&
            detail != null &&
            !detail.isLocked &&
            locator.isRegistered<StudentActivityRepository>();
        Future<void> openNotes(int? seconds) async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => NotesScreen(
                lessonId: detail!.id,
                lesson: detail.title,
                course: courseTitle,
                atSeconds: seconds,
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Lesson')),
          body: ListView(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            children: [
              Text(
                detail?.title ?? lesson.title,
                style: TextFontStyle.headline,
              ),
              const SizedBox(height: AppSizes.sm),
              Text(courseTitle, style: TextFontStyle.caption),
              const SizedBox(height: AppSizes.lg),
              if (state.busy && detail == null)
                const SkeletonCard(semanticLabel: 'Loading lesson'),
              if (state.cached) ...[
                StatusBanner(
                  title: saved != null ? 'Playing offline' : 'Reading offline',
                  message: saved != null
                      ? 'Playing the downloaded file from this device.'
                      : 'A saved copy of this article is available.',
                  tone: StatusTone.warning,
                ),
                const SizedBox(height: AppSizes.md),
              ],
              if (state.error != null) ...[
                StatusBanner(
                  title: ApiFeedback.message(state.error!),
                  tone: StatusTone.error,
                  actionLabel:
                      detail == null ||
                          (!article && playback == null && saved == null)
                      ? 'Retry'
                      : null,
                  onAction:
                      detail == null ||
                          (!article && playback == null && saved == null)
                      ? cubit.load
                      : null,
                ),
                const SizedBox(height: AppSizes.md),
              ],
              if (detail != null) ...[
                if (playback != null && pdf)
                  LessonPdfViewer(
                    key: ValueKey(detail.id),
                    playback: playback,
                    renew: cubit.renewPlayback,
                    onRead:
                        enrolled &&
                            !completed &&
                            !state.saving &&
                            !state.pending
                        ? () => cubit.savePosition(0, completed: true)
                        : null,
                  )
                else if (playback != null || saved != null)
                  LessonMediaPlayer(
                    key: ValueKey(detail.id),
                    playback: playback,
                    localFile: saved?.file,
                    localExpiresAt: saved?.expiresAt,
                    isAudio: audio,
                    resumeSeconds: state.resumeSeconds,
                    renew: cubit.renewPlayback,
                    onCheckpoint: cubit.savePosition,
                    onNotes: canNote ? openNotes : null,
                  ),
                if (enrolled &&
                    !detail.isLocked &&
                    (detail.type == 'video' || detail.type == 'audio') &&
                    (playback != null || saved != null)) ...[
                  const SizedBox(height: AppSizes.md),
                  if (saved != null)
                    StatusBanner(
                      title: 'Downloaded',
                      message: '${saved.sizeLabel} - available in Downloads',
                      tone: StatusTone.success,
                      icon: Icons.download_done,
                    )
                  else
                    LessonDownloadAction(
                      lesson: detail,
                      courseTitle: courseTitle,
                    ),
                ],
                if (detail.content?.trim().isNotEmpty == true) ...[
                  if (playback != null) const SizedBox(height: AppSizes.lg),
                  AppCard(
                    child: SelectableText(
                      detail.content!,
                      style: TextFontStyle.body,
                    ),
                  ),
                ] else if (article)
                  const StatusBanner(title: 'No article content available.'),
                if (canNote &&
                    (article ||
                        pdf ||
                        (playback == null && saved == null))) ...[
                  const SizedBox(height: AppSizes.md),
                  CustomButton(
                    title: 'Lesson notes',
                    icon: Icons.note_alt_outlined,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => openNotes(null),
                  ),
                ],
                if (enrolled) ...[
                  const SizedBox(height: AppSizes.lg),
                  if (completed && !state.pending)
                    const StatusBanner(
                      title: 'Lesson completed',
                      tone: StatusTone.success,
                    )
                  else if (state.pending)
                    StatusBanner(
                      title: 'Progress saved on this device',
                      message: 'Waiting for server sync.',
                      tone: StatusTone.warning,
                      actionLabel: 'Sync now',
                      onAction: state.saving ? null : cubit.syncPending,
                    )
                  else if (state.saving)
                    const StatusBanner(title: 'Saving progress'),
                  if (!completed &&
                      !state.pending &&
                      article &&
                      detail.content?.trim().isNotEmpty == true)
                    CustomButton(
                      title: 'Mark as completed',
                      icon: Icons.check_circle_outline,
                      isLoading: state.saving,
                      onPressed: cubit.completeArticle,
                    ),
                ],
              ],
            ],
          ),
        );
      },
    ),
  );
}
