import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../../helpers/di.dart';
import '../repository/learning_local_repository.dart';
import '../repository/media_download_repository.dart';
import '../bloc/course_detail_cubit.dart';
import '../model/learning_course.dart';
import '../model/course_page.dart';
import '../model/lesson_progress.dart';
import 'live_lesson_screen.dart';
import 'checkout_screen.dart';
import 'certificates_screen.dart';
import '../repository/commerce_repository.dart';
import '../repository/course_repository.dart';
import 'widgets/course_cover.dart';
import 'widgets/student_action_tile.dart';
import 'reviews_screen.dart';
import 'assessments_screen.dart';
import 'discussion_screen.dart';
import '../../discussion/repository/discussion_repository.dart';
import '../repository/assessment_repository.dart';
import '../repository/student_activity_repository.dart';

class LiveCourseDetailScreen extends StatelessWidget {
  const LiveCourseDetailScreen({
    super.key,
    required this.course,
    required this.repository,
    this.onEnrollmentChanged,
  });
  final LearningCourse course;
  final CourseRepository repository;
  final VoidCallback? onEnrollmentChanged;

  Future<void> _leave(BuildContext context) async {
    final cubit = context.read<CourseDetailCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave this course?'),
        content: const Text(
          'You will lose access to its lessons. Your progress is retained. This does not initiate a refund.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave course'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.changeEnrollment(enroll: false);
      if (!cubit.state.course.enrolled &&
          locator.isRegistered<LearningLocalRepository>()) {
        final local = locator<LearningLocalRepository>();
        final session = local.sessionId;
        if (session != null) {
          try {
            if (locator.isRegistered<MediaDownloadRepository>()) {
              await locator<MediaDownloadRepository>().removeCourse(
                session,
                cubit.state.course.id,
              );
            }
            await local.removeCourseArticles(session, cubit.state.course.id);
          } on Object {
            /* Cache is time-limited. */
          }
        }
      }
    }
  }

  Future<void> _openLesson(
    BuildContext context,
    LearningCourse course,
    CourseLesson lesson,
    LessonProgress? progress,
  ) async {
    final cubit = context.read<CourseDetailCubit>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => LiveLessonScreen(
          courseTitle: course.title,
          enrolled: course.enrolled,
          lesson: lesson,
          repository: repository,
          progress: progress,
          onProgressChanged: () {
            if (!cubit.isClosed) cubit.load();
            onEnrollmentChanged?.call();
          },
        ),
      ),
    );
    if (!cubit.isClosed) {
      await cubit.load();
    }
    onEnrollmentChanged?.call();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CourseDetailCubit(
      repository,
      course,
      activity: locator.isRegistered<StudentActivityRepository>()
          ? locator<StudentActivityRepository>()
          : null,
    )..load(),
    child: BlocConsumer<CourseDetailCubit, CourseDetailState>(
      listenWhen: (before, after) =>
          after.notice != null && before.notice != after.notice,
      listener: (context, state) {
        onEnrollmentChanged?.call();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.notice!)));
      },
      builder: (context, state) {
        final course = state.course;
        final cubit = context.read<CourseDetailCubit>();
        final available =
            state.lessons?.where((lesson) => !lesson.isLocked).toList() ??
            <CourseLesson>[];
        final next = available
            .where(
              (lesson) => state.progress?.lessons[lesson.id]?.completed != true,
            )
            .firstOrNull;
        final started = available
            .where(
              (lesson) =>
                  state.progress?.lessons[lesson.id]?.status == 'in_progress',
            )
            .toList();
        started.sort(
          (a, b) => state.progress!.lessons[b.id]!.updatedAt.compareTo(
            state.progress!.lessons[a.id]!.updatedAt,
          ),
        );
        final resume = started.firstOrNull ?? next ?? available.firstOrNull;
        return Scaffold(
          appBar: AppBar(
            title: Text(course.enrolled ? 'Course overview' : 'Course detail'),
            actions: [
              if (cubit.activity != null &&
                  state.verified &&
                  course.isBookmarked != null)
                IconButton(
                  tooltip: course.isBookmarked!
                      ? 'Remove from wishlist'
                      : 'Save to wishlist',
                  onPressed: state.busy ? null : cubit.toggleBookmark,
                  icon: Icon(
                    course.isBookmarked!
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                  ),
                ),
            ],
          ),
          bottomNavigationBar: state.verified
              ? SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.lg),
                    child: course.enrolled
                        ? CustomButton(
                            title: 'Leave course',
                            variant: CustomButtonVariant.secondary,
                            isLoading: state.busy,
                            onPressed: () => _leave(context),
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Text(
                                  course.priceLabel,
                                  style: TextFontStyle.headline,
                                ),
                              ),
                              const SizedBox(width: AppSizes.md),
                              Expanded(
                                child: CustomButton(
                                  title: course.price == 0
                                      ? 'Enroll free'
                                      : 'Checkout',
                                  isLoading: state.busy,
                                  onPressed:
                                      state.busy || course.status != 'published'
                                      ? null
                                      : course.price == 0
                                      ? () =>
                                            cubit.changeEnrollment(enroll: true)
                                      : !locator
                                            .isRegistered<CommerceRepository>()
                                      ? null
                                      : () async {
                                          await Navigator.of(
                                            context,
                                          ).push<void>(
                                            MaterialPageRoute(
                                              builder: (_) => CheckoutScreen(
                                                course: course,
                                              ),
                                            ),
                                          );
                                          if (!cubit.isClosed) {
                                            await cubit.load();
                                          }
                                          onEnrollmentChanged?.call();
                                        },
                                ),
                              ),
                            ],
                          ),
                  ),
                )
              : null,
          body: RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              children: [
                CourseCover(
                  subject: course.cover,
                  thumbnailUrl: course.thumbnailUrl,
                  aspectRatio: 16 / 9,
                ),
                const SizedBox(height: AppSizes.lg),
                Text(course.category, style: TextFontStyle.caption),
                Text(course.title, style: TextFontStyle.headline),
                if (state.verified &&
                    course.enrolled &&
                    locator.isRegistered<AssessmentRepository>()) ...[
                  const SizedBox(height: AppSizes.md),
                  StudentActionTile(
                    title: 'Assessments',
                    subtitle: 'Quizzes and assignments',
                    icon: Icons.quiz_outlined,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => AssessmentsScreen(course: course),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: AppSizes.sm),
                Text('By ${course.instructor}', style: TextFontStyle.body),
                const SizedBox(height: AppSizes.sm),
                Wrap(
                  spacing: AppSizes.md,
                  runSpacing: AppSizes.xs,
                  children: [
                    Text(
                      '${course.lessonCount} lessons',
                      style: TextFontStyle.caption,
                    ),
                    Text(course.level, style: TextFontStyle.caption),
                    Text(
                      '★ ${course.rating} (${course.ratingCount})',
                      style: TextFontStyle.caption,
                    ),
                    Text(
                      '${course.studentCount} students',
                      style: TextFontStyle.caption,
                    ),
                  ],
                ),
                if (course.enrolled) ...[
                  const SizedBox(height: AppSizes.md),
                  const StatusBanner(
                    title: 'Enrolled',
                    tone: StatusTone.success,
                  ),
                  if (course.hasProgress) ...[
                    const SizedBox(height: AppSizes.sm),
                    LinearProgressIndicator(value: course.progress),
                    Text(
                      '${course.percentage}% complete',
                      style: TextFontStyle.caption,
                    ),
                  ],
                ],
                if (course.enrolled &&
                    state.verified &&
                    !state.busy &&
                    resume != null) ...[
                  const SizedBox(height: AppSizes.md),
                  CustomButton(
                    title: course.completed
                        ? 'Review lessons'
                        : 'Continue learning',
                    icon: Icons.play_arrow_rounded,
                    onPressed: () => _openLesson(
                      context,
                      course,
                      resume,
                      state.progress?.lessons[resume.id],
                    ),
                  ),
                ],
                if (state.error != null) ...[
                  const SizedBox(height: AppSizes.md),
                  StatusBanner(
                    title: ApiFeedback.message(state.error!),
                    tone: StatusTone.error,
                    actionLabel: 'Refresh',
                    onAction: cubit.load,
                  ),
                ],
                const SizedBox(height: AppSizes.sectionGap),
                if (state.verified &&
                    course.enrolled &&
                    locator.isRegistered<DiscussionRepository>()) ...[
                  StudentActionTile(
                    title: 'Course discussion',
                    subtitle: 'Ask questions and learn together',
                    icon: Icons.chat_bubble_outline,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => DiscussionScreen(course: course),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.sectionGap),
                ],
                if (state.verified &&
                    course.enrolled &&
                    state.progress?.percent == 100 &&
                    locator.isRegistered<CommerceRepository>()) ...[
                  StudentActionTile(
                    title: 'Course certificate',
                    subtitle: 'Claim your certificate of completion',
                    icon: Icons.workspace_premium_outlined,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) =>
                            CertificatePreviewScreen(course: course),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.sectionGap),
                ],
                Text('About this course', style: TextFontStyle.cardTitle),
                const SizedBox(height: AppSizes.sm),
                Text(
                  course.description.isEmpty
                      ? 'No description available.'
                      : course.description,
                  style: TextFontStyle.body,
                ),
                const SizedBox(height: AppSizes.sectionGap),
                if (state.verified && cubit.activity != null) ...[
                  StudentActionTile(
                    title: 'Course reviews',
                    subtitle: '${course.ratingCount} ratings',
                    icon: Icons.star_outline_rounded,
                    onTap: state.busy
                        ? null
                        : () async {
                            await Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => ReviewsScreen(course: course),
                              ),
                            );
                            if (!cubit.isClosed) {
                              await cubit.load();
                            }
                          },
                  ),
                  const SizedBox(height: AppSizes.sectionGap),
                ],
                Text('Curriculum', style: TextFontStyle.cardTitle),
                const SizedBox(height: AppSizes.sm),
                if (state.busy && state.lessons == null)
                  const SkeletonCard(semanticLabel: 'Loading curriculum')
                else if (state.lessons != null) ...[
                  if (state.lessons!.isEmpty)
                    const Text('No lessons have been added yet.'),
                  for (final lesson in state.lessons!) ...[
                    AppCard(
                      onTap:
                          state.verified &&
                              !state.busy &&
                              !lesson.isLocked &&
                              (course.enrolled || lesson.isPreview)
                          ? () => _openLesson(
                              context,
                              course,
                              lesson,
                              state.progress?.lessons[lesson.id],
                            )
                          : null,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          lesson.isLocked
                              ? Icons.lock_outline
                              : state.progress?.lessons[lesson.id]?.completed ==
                                    true
                              ? Icons.check_circle_outline
                              : Icons.menu_book_outlined,
                          color: AppColors.textSecondary,
                        ),
                        title: Text(lesson.title),
                        subtitle: Text(
                          state.progress?.lessons[lesson.id]?.completed == true
                              ? 'Completed'
                              : lesson.durationLabel,
                        ),
                        trailing: lesson.isPreview
                            ? const Text('Preview')
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}
