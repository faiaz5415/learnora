import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../../student/presentation/widgets/course_cover.dart';
import '../bloc/management_cubits.dart';
import '../model/remote_management.dart';
import 'live_course_editor_screen.dart';
import 'live_managed_course_screen.dart';
import 'widgets/management_filters.dart';

Future<void> refreshManagement(BuildContext context) async {
  final courses = context.read<ManagementListCubit<ManagedCourseData>>();
  final dashboard = context.read<ManagementDashboardCubit>();
  await Future.wait([courses.refresh(), dashboard.refresh()]);
}

Future<void> openCourseCreator(BuildContext context, AuthUser actor) async {
  await Navigator.of(context).push<ManagedCourseData>(
    MaterialPageRoute(builder: (_) => LiveCourseEditorScreen(actor: actor)),
  );
  if (context.mounted) {
    await refreshManagement(context);
  }
}

class LiveManagedCoursesScreen extends StatelessWidget {
  const LiveManagedCoursesScreen({super.key, required this.actor});
  final AuthUser actor;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<
        ManagementListCubit<ManagedCourseData>,
        ManagementListState<ManagedCourseData>
      >(
        builder: (context, state) {
          final cubit = context.read<ManagementListCubit<ManagedCourseData>>();
          final admin = actor.role == AppRole.admin;
          return WorkspacePage(
            onRefresh: cubit.refresh,
            children: [
              WorkspaceHeader(title: admin ? 'Courses' : 'My Courses'),
              const SizedBox(height: AppSizes.lg),
              CustomTextField(
                label: 'Search courses',
                hint: 'Title, category or instructor',
                prefixIcon: const Icon(Icons.search),
                textInputAction: TextInputAction.search,
                onFieldSubmitted: cubit.search,
                onChanged: (query) {
                  if (query.isEmpty) {
                    cubit.search('');
                  }
                },
              ),
              const SizedBox(height: AppSizes.md),
              ManagementFilters(
                labels: const ['All', 'Published', 'Draft', 'Archived'],
                selected: state.filter.isEmpty
                    ? 'All'
                    : '${state.filter[0].toUpperCase()}${state.filter.substring(1)}',
                onSelected: (filter) =>
                    cubit.filter(filter == 'All' ? '' : filter.toLowerCase()),
              ),
              const SizedBox(height: AppSizes.md),
              CustomButton(
                title: 'Create course',
                icon: Icons.add,
                onPressed: () => openCourseCreator(context, actor),
              ),
              const SizedBox(height: AppSizes.md),
              if (state.error != null) ...[
                StatusBanner(
                  title: state.error!,
                  tone: StatusTone.error,
                  actionLabel: 'Retry',
                  onAction: cubit.refresh,
                ),
                const SizedBox(height: AppSizes.md),
              ],
              if (state.busy && state.items.isEmpty)
                const SkeletonCard(semanticLabel: 'Loading courses'),
              if (!state.busy && state.items.isEmpty && state.error == null)
                const StateView(
                  title: 'No courses found',
                  message: 'Change your search or status, or create a course.',
                  icon: Icons.menu_book_outlined,
                ),
              for (final course in state.items) ...[
                LiveManagedCourseCard(
                  course: course,
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => LiveManagedCourseScreen(
                          id: course.id,
                          actor: actor,
                        ),
                      ),
                    );
                    if (context.mounted) {
                      await refreshManagement(context);
                    }
                  },
                ),
                const SizedBox(height: AppSizes.md),
              ],
              if (state.hasNext)
                CustomButton(
                  title: 'Load more',
                  variant: CustomButtonVariant.secondary,
                  isLoading: state.busy,
                  onPressed: state.busy ? null : cubit.more,
                ),
            ],
          );
        },
      );
}

class LiveManagedCourseCard extends StatelessWidget {
  const LiveManagedCourseCard({
    super.key,
    required this.course,
    required this.onTap,
  });
  final ManagedCourseData course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 86,
          child: CourseCover(subject: '', thumbnailUrl: course.thumbnailUrl),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(course.title, style: TextFontStyle.cardTitle),
              Text(course.instructorName, style: TextFontStyle.caption),
              Text(
                '${course.lessonCount} lessons • ${course.studentCount} learners',
                style: TextFontStyle.caption,
              ),
              const SizedBox(height: AppSizes.sm),
              StatusChip(
                label: course.statusLabel,
                tone: course.status == 'published'
                    ? StatusTone.success
                    : StatusTone.info,
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right),
      ],
    ),
  );
}
