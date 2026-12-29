import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../discussion/presentation/live_discussion_screen.dart';
import '../../instructor/presentation/widgets/instructor_action_tile.dart';
import '../../navigation/presentation/widgets/role_detail_page.dart';
import '../../student/presentation/widgets/course_cover.dart';
import '../bloc/management_cubits.dart';
import '../model/remote_management.dart';
import '../repository/management_repository.dart';
import 'live_course_editor_screen.dart';
import 'live_learner_roster_screen.dart';
import 'live_lesson_manager_screen.dart';
import 'live_media_library_screen.dart';
import 'live_managed_quizzes_screen.dart';

class LiveManagedCourseScreen extends StatelessWidget {
  const LiveManagedCourseScreen({
    super.key,
    required this.id,
    required this.actor,
  });
  final String id;
  final AuthUser actor;

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message, {
    bool destructive = false,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: destructive
                  ? FilledButton.styleFrom(backgroundColor: AppColors.error)
                  : null,
              child: const Text('Confirm'),
            ),
          ],
        ),
      ) ==
      true;

  String _statusAction(String status) => switch (status) {
    'published' => 'Publish course',
    'draft' => 'Unpublish course',
    'archived' => 'Archive course',
    _ => 'Change status',
  };

  Future<void> _changeStatus(
    BuildContext context,
    ManagedCourseData course,
    String status,
  ) async {
    final cubit = context.read<ManagedCourseCubit>();
    final confirmed = await _confirm(
      context,
      '${_statusAction(status)}?',
      '${course.title} will be ${status == 'draft' ? 'returned to draft' : status}. The server will validate this change.',
    );
    if (confirmed && context.mounted) {
      await cubit.changeStatus(status);
    }
  }

  Future<void> _delete(BuildContext context, ManagedCourseData course) async {
    final cubit = context.read<ManagedCourseCubit>();
    final confirmed = await _confirm(
      context,
      'Delete course?',
      'Permanently delete "${course.title}"? This action cannot be undone.',
      destructive: true,
    );
    if (confirmed && context.mounted) {
      await cubit.delete();
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ManagedCourseCubit(locator<ManagementRepository>(), id, actor)
          ..refresh(),
    child: BlocConsumer<ManagedCourseCubit, ManagedCourseState>(
      listener: (context, state) {
        if (state.deleted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Course deleted.')));
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final cubit = context.read<ManagedCourseCubit>();
        final course = state.course;
        final enabled = state.verified && !state.busy;
        return RoleDetailPage(
          role: actor.role,
          title: actor.role == AppRole.admin
              ? 'Course detail'
              : 'Course workspace',
          sample: false,
          actions: [
            IconButton(
              tooltip: 'Refresh course',
              onPressed: state.busy ? null : cubit.refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
          children: [
            if (state.busy && course == null)
              const SkeletonCard(semanticLabel: 'Loading course'),
            if (state.error != null)
              StatusBanner(
                title: state.error!,
                tone: StatusTone.error,
                actionLabel: 'Reload course',
                onAction: cubit.refresh,
              ),
            if (course != null) ...[
              CourseCover(
                subject: '',
                thumbnailUrl: course.thumbnailUrl,
                aspectRatio: 16 / 9,
              ),
              Text(course.title, style: TextFontStyle.headline),
              Text('By ${course.instructorName}', style: TextFontStyle.caption),
              Wrap(
                spacing: AppSizes.sm,
                runSpacing: AppSizes.sm,
                children: [
                  StatusChip(
                    label: course.statusLabel,
                    tone: course.status == 'published'
                        ? StatusTone.success
                        : StatusTone.warning,
                  ),
                  StatusChip(label: course.category),
                  StatusChip(label: course.level),
                ],
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Course information',
                      style: TextFontStyle.sectionTitle,
                    ),
                    const SizedBox(height: AppSizes.md),
                    Text(
                      '${course.lessonCount} lessons • ${course.studentCount} learners',
                      style: TextFontStyle.bodyStrong,
                    ),
                    Text(
                      course.price == 0 ? 'Free course' : 'BDT ${course.price}',
                      style: TextFontStyle.body,
                    ),
                    const Divider(),
                    Text(
                      course.description.isEmpty
                          ? 'No description provided.'
                          : course.description,
                    ),
                  ],
                ),
              ),
              Text('Manage course', style: TextFontStyle.sectionTitle),
              InstructorActionTile(
                title: 'Edit course',
                subtitle: 'Title, description, category and price',
                icon: Icons.edit_outlined,
                onTap: !enabled
                    ? null
                    : () async {
                        await Navigator.of(context).push<ManagedCourseData>(
                          MaterialPageRoute(
                            builder: (_) => LiveCourseEditorScreen(
                              actor: actor,
                              initial: course,
                            ),
                          ),
                        );
                        if (!cubit.isClosed) {
                          await cubit.refresh();
                        }
                      },
              ),
              InstructorActionTile(
                title: 'Learners',
                subtitle: 'Enrollment and lesson progress',
                icon: Icons.people_outline,
                onTap: !enabled
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => LiveLearnerRosterScreen(
                            course: course,
                            role: actor.role,
                          ),
                        ),
                      ),
              ),
              InstructorActionTile(
                title: 'Course discussion',
                subtitle: 'Moderate and reply to course messages',
                icon: Icons.forum_outlined,
                onTap: !enabled
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => LiveDiscussionScreen(
                            courseId: course.id,
                            courseTitle: course.title,
                          ),
                        ),
                      ),
              ),
              InstructorActionTile(
                title: 'Manage lessons',
                subtitle: 'Add, edit and reorder the curriculum',
                icon: Icons.menu_book_outlined,
                onTap: !enabled
                    ? null
                    : () async {
                        await Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => LiveLessonManagerScreen(
                              course: course,
                              role: actor.role,
                            ),
                          ),
                        );
                        if (!cubit.isClosed) {
                          await cubit.refresh();
                        }
                      },
              ),
              InstructorActionTile(
                title: 'Media library',
                subtitle: 'Upload and manage course media',
                icon: Icons.video_library_outlined,
                onTap: !enabled
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              LiveMediaLibraryScreen(role: actor.role),
                        ),
                      ),
              ),
              InstructorActionTile(
                title: 'Manage quizzes',
                subtitle: 'Edit questions and review results',
                icon: Icons.quiz_outlined,
                onTap: !enabled
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => LiveManagedQuizzesScreen(
                            course: course,
                            role: actor.role,
                          ),
                        ),
                      ),
              ),
              Text('Course status', style: TextFontStyle.sectionTitle),
              for (final status in course.allowedStatuses)
                CustomButton(
                  title: _statusAction(status),
                  isLoading: state.busy,
                  variant: status == 'published'
                      ? CustomButtonVariant.primary
                      : CustomButtonVariant.secondary,
                  onPressed:
                      enabled &&
                          (status != 'published' || course.lessonCount > 0)
                      ? () => _changeStatus(context, course, status)
                      : null,
                ),
              if (course.status == 'draft' && course.lessonCount == 0)
                const StatusBanner(
                  title: 'Add lessons before publishing',
                  message: 'An empty course cannot be published.',
                ),
              if (course.studentCount > 0)
                const StatusBanner(
                  title: 'Course has enrolled learners',
                  message:
                      'Deletion is unavailable. Allowed status changes depend on the server.',
                ),
              CustomButton(
                title: 'Delete course',
                icon: Icons.delete_outline,
                variant: CustomButtonVariant.secondary,
                isLoading: state.busy,
                onPressed: enabled && course.studentCount == 0
                    ? () => _delete(context, course)
                    : null,
              ),
            ],
          ],
        );
      },
    ),
  );
}
