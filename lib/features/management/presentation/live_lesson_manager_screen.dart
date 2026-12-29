import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/presentation/widgets/role_detail_page.dart';
import '../bloc/curriculum_cubits.dart';
import '../model/remote_management.dart';
import '../model/teaching_content.dart';
import '../repository/teaching_repository.dart';
import 'live_lesson_editor_screen.dart';
import 'live_media_library_screen.dart';

class LiveLessonManagerScreen extends StatelessWidget {
  const LiveLessonManagerScreen({
    super.key,
    required this.course,
    required this.role,
  });
  final ManagedCourseData course;
  final AppRole role;

  Future<void> _openEditor(BuildContext context, {String? id}) async {
    final cubit = context.read<CurriculumCubit>();
    await Navigator.of(context).push<ManagedLesson>(
      MaterialPageRoute(
        builder: (_) =>
            LiveLessonEditorScreen(course: course, role: role, lessonId: id),
      ),
    );
    if (!cubit.isClosed) {
      await cubit.refresh();
    }
  }

  Future<void> _delete(BuildContext context, ManagedLesson lesson) async {
    final cubit = context.read<CurriculumCubit>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete lesson?'),
        content: Text(
          'Permanently remove "${lesson.title}" from this course? This may affect learner progress.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await cubit.delete(lesson);
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        CurriculumCubit(locator<TeachingRepository>(), course.id)..refresh(),
    child: BlocConsumer<CurriculumCubit, CurriculumState>(
      listenWhen: (_, state) => state.notice != null,
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.notice!))),
      builder: (context, state) {
        final cubit = context.read<CurriculumCubit>();
        final enabled = state.verified && !state.busy;
        return RoleDetailPage(
          role: role,
          sample: false,
          title: 'Manage lessons',
          actions: [
            IconButton(
              tooltip: 'Refresh lessons',
              onPressed: state.busy ? null : cubit.refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: CustomButton(
            title: 'Add lesson',
            icon: Icons.add,
            isLoading: state.busy,
            onPressed: enabled ? () => _openEditor(context) : null,
          ),
          children: [
            Text(course.title, style: TextFontStyle.headline),
            CustomButton(
              title: 'Media library',
              icon: Icons.video_library_outlined,
              variant: CustomButtonVariant.secondary,
              onPressed: state.busy
                  ? null
                  : () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => LiveMediaLibraryScreen(role: role),
                      ),
                    ),
            ),
            if (state.error != null)
              StatusBanner(
                title: state.error!,
                tone: StatusTone.error,
                actionLabel: 'Reload curriculum',
                onAction: cubit.refresh,
              ),
            if (state.busy && state.lessons.isEmpty)
              const SkeletonCard(semanticLabel: 'Loading curriculum'),
            if (state.verified && state.lessons.isEmpty)
              const StateView(
                title: 'No lessons yet',
                message: 'Add your first lesson before publishing this course.',
                icon: Icons.menu_book_outlined,
              ),
            if (state.lessons.isNotEmpty)
              Text(
                '${state.lessons.length} lessons',
                style: TextFontStyle.sectionTitle,
              ),
            for (var i = 0; i < state.lessons.length; i++)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primaryContainer,
                          child: Text(
                            '${i + 1}',
                            style: TextFontStyle.bodyStrong,
                          ),
                        ),
                        const SizedBox(width: AppSizes.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.lessons[i].title,
                                style: TextFontStyle.cardTitle,
                              ),
                              Text(
                                state.lessons[i].type.name.toUpperCase(),
                                style: TextFontStyle.caption,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit lesson',
                          onPressed: enabled
                              ? () => _openEditor(
                                  context,
                                  id: state.lessons[i].id,
                                )
                              : null,
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ],
                    ),
                    if (state.lessons[i].preview)
                      const StatusChip(label: 'Free preview'),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: 'Move lesson up',
                          onPressed: enabled && i > 0
                              ? () => cubit.move(i, i - 1)
                              : null,
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          tooltip: 'Move lesson down',
                          onPressed: enabled && i < state.lessons.length - 1
                              ? () => cubit.move(i, i + 1)
                              : null,
                          icon: const Icon(Icons.arrow_downward),
                        ),
                        IconButton(
                          tooltip: 'Delete lesson',
                          onPressed: enabled
                              ? () => _delete(context, state.lessons[i])
                              : null,
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
