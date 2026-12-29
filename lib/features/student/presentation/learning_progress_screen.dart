import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/recoverable_content.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../bloc/catalog_cubit.dart';
import '../bloc/learning_progress_cubit.dart';
import '../repository/course_repository.dart';
import '../repository/learning_local_repository.dart';
import 'course_detail_screen.dart';
import 'widgets/student_detail_page.dart';

Future<void> openLearningProgress(BuildContext context) {
  final repository = context.read<CourseRepository>();
  final enrolled = context.read<MyCoursesCubit>();
  final catalog = context.read<CatalogCubit>();
  final featured = context.read<FeaturedCoursesCubit>();
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => LearningProgressScreen(
        repository: repository,
        onChanged: () {
          if (!enrolled.isClosed) enrolled.refresh();
          if (!catalog.isClosed) catalog.refresh();
          if (!featured.isClosed) featured.refresh();
        },
      ),
    ),
  );
}

class LearningProgressScreen extends StatelessWidget {
  const LearningProgressScreen({
    super.key,
    required this.repository,
    this.onChanged,
  });
  final CourseRepository repository;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LearningProgressCubit(
      repository,
      locator.isRegistered<LearningLocalRepository>()
          ? locator<LearningLocalRepository>()
          : null,
    )..load(),
    child: BlocBuilder<LearningProgressCubit, LearningProgressState>(
      builder: (context, state) {
        final cubit = context.read<LearningProgressCubit>();
        final known = state.rows.where((row) => row.details != null).toList();
        final completed = known.fold<int>(
          0,
          (sum, row) => sum + row.details!.completedLessons,
        );
        final total = known.fold<int>(
          0,
          (sum, row) => sum + row.details!.totalLessons,
        );
        final percent = total == 0
            ? 0.0
            : (completed / total).clamp(0.0, 1.0).toDouble();
        return StudentDetailPage(
          title: 'Learning progress',
          showSample: false,
          actions: [
            IconButton(
              tooltip: 'Refresh progress',
              onPressed: state.loading ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
          children: [
            if (state.pending > 0)
              StatusBanner(
                title: '${state.pending} lesson changes waiting to sync',
                tone: StatusTone.warning,
                actionLabel: 'Sync now',
                onAction: cubit.load,
              ),
            if (state.syncMessage != null)
              StatusBanner(title: state.syncMessage!, tone: StatusTone.warning),
            RecoverableContent(
              phase: state.loading
                  ? (state.rows.isEmpty
                        ? ContentPhase.loading
                        : ContentPhase.refreshing)
                  : state.error != null
                  ? ContentPhase.failed
                  : state.rows.isEmpty
                  ? ContentPhase.empty
                  : ContentPhase.ready,
              cachedContent: state.rows.isNotEmpty,
              message: state.error == null
                  ? null
                  : ApiFeedback.message(state.error!),
              onRetry: cubit.load,
              emptyTitle: 'No courses yet',
              emptyMessage: 'Enroll in a course to track your learning.',
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (known.isNotEmpty)
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.hasNext || known.length != state.rows.length
                                ? 'Loaded course progress'
                                : 'Overall progress',
                            style: TextFontStyle.sectionTitle,
                          ),
                          const SizedBox(height: AppSizes.md),
                          Text(
                            '${(percent * 100).round()}%',
                            style: TextFontStyle.headline,
                          ),
                          LinearProgressIndicator(
                            value: percent,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(height: AppSizes.sm),
                          Text(
                            '$completed of $total lessons completed',
                            style: TextFontStyle.caption,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSizes.md),
                  Text('Course breakdown', style: TextFontStyle.sectionTitle),
                  const SizedBox(height: AppSizes.sm),
                  for (final row in state.rows) ...[
                    AppCard(
                      onTap: () async {
                        await Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => CourseDetailScreen(
                              course: row.course,
                              repository: repository,
                              onEnrollmentChanged: onChanged,
                            ),
                          ),
                        );
                        if (!cubit.isClosed) await cubit.load();
                        onChanged?.call();
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  row.course.title,
                                  style: TextFontStyle.cardTitle,
                                ),
                              ),
                              Text(
                                '${row.course.percentage}%',
                                style: TextFontStyle.bodyStrong.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.sm),
                          LinearProgressIndicator(
                            value: row.course.progress,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(height: AppSizes.sm),
                          Text(
                            row.details == null
                                ? 'Detailed progress unavailable'
                                : '${row.details!.completedLessons} of ${row.details!.totalLessons} lessons',
                            style: TextFontStyle.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                  ],
                  if (state.hasNext)
                    CustomButton(
                      title: 'Load more',
                      isLoading: state.loading,
                      onPressed: () => cubit.load(more: true),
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
