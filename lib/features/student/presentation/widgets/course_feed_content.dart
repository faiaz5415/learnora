import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../common_widgets/custom_button.dart';
import '../../../../common_widgets/recoverable_content.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../networks/exception_handler/api_feedback.dart';
import '../../bloc/catalog_cubit.dart';
import '../../model/learning_course.dart';
import '../../repository/course_repository.dart';
import '../course_detail_screen.dart';
import 'course_card.dart';

Future<void> openCourseDetail(BuildContext context, LearningCourse course) {
  final repository = context.read<CourseRepository>();
  final catalog = context.read<CatalogCubit>();
  final enrolled = context.read<MyCoursesCubit>();
  final featured = context.read<FeaturedCoursesCubit>();
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => CourseDetailScreen(
        course: course,
        repository: repository,
        onEnrollmentChanged: () {
          if (!catalog.isClosed) catalog.refresh();
          if (!enrolled.isClosed) enrolled.refresh();
          if (!featured.isClosed) featured.refresh();
        },
      ),
    ),
  );
}

class CourseFeedContent extends StatelessWidget {
  const CourseFeedContent({
    super.key,
    required this.state,
    required this.courses,
    required this.onRetry,
    required this.emptyTitle,
    required this.emptyMessage,
    this.onEmpty,
    this.emptyAction,
    this.onLoadMore,
  });
  final CatalogState state;
  final List<LearningCourse> courses;
  final VoidCallback onRetry;
  final String emptyTitle, emptyMessage;
  final VoidCallback? onEmpty, onLoadMore;
  final String? emptyAction;

  @override
  Widget build(BuildContext context) {
    final hasContent = state.courses.isNotEmpty;
    final phase = state.error != null
        ? ContentPhase.failed
        : state.isLoading
        ? (hasContent ? ContentPhase.refreshing : ContentPhase.loading)
        : courses.isEmpty && !(state.hasNext && onLoadMore != null)
        ? ContentPhase.empty
        : ContentPhase.ready;
    return RecoverableContent(
      phase: phase,
      cachedContent: hasContent,
      loadingCount: 2,
      message: state.error == null ? null : ApiFeedback.message(state.error!),
      emptyTitle: emptyTitle,
      emptyMessage: emptyMessage,
      onRetry: phase == ContentPhase.empty ? onEmpty : onRetry,
      retryLabel: phase == ContentPhase.empty
          ? (emptyAction ?? 'Explore courses')
          : 'Retry',
      content: Column(
        children: [
          for (final course in courses) ...[
            CourseCard(
              course: course,
              onTap: () => openCourseDetail(context, course),
            ),
            const SizedBox(height: AppSizes.md),
          ],
          if (state.hasNext && onLoadMore != null)
            CustomButton(
              title: 'Load more',
              variant: CustomButtonVariant.secondary,
              isLoading: state.isLoading,
              onPressed: onLoadMore,
            ),
        ],
      ),
    );
  }
}
