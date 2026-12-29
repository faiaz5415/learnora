import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../bloc/activity_list_cubit.dart';
import '../model/activity_page.dart';
import '../model/learning_course.dart';
import '../model/remote_assessment.dart';
import '../repository/assessment_repository.dart';
import '../repository/course_repository.dart';
import 'live_assignment_screen.dart';
import 'live_quiz_screen.dart';
import 'widgets/activity_list_body.dart';
import 'widgets/student_action_tile.dart';
import 'widgets/student_detail_page.dart';

class LiveAssessmentsScreen extends StatelessWidget {
  const LiveAssessmentsScreen({super.key, this.course});
  final LearningCourse? course;
  @override
  Widget build(BuildContext context) {
    final selected = course;
    if (selected != null) return _CourseAssessments(course: selected);
    final repository = locator<CourseRepository>();
    return BlocProvider(
      create: (_) => ActivityListCubit<LearningCourse>((page) async {
        final result = await repository.enrolled(page: page);
        return ActivityPage(result.courses, result.page, result.hasNext);
      })..load(),
      child: ActivityListBody<LearningCourse>(
        title: 'Assessments',
        header: const Text(
          'Select an enrolled course to view its quizzes and assignments.',
        ),
        emptyMessage: 'Enroll in a course to access its assessments.',
        icon: Icons.quiz_outlined,
        itemBuilder: (context, course, busy) => StudentActionTile(
          title: course.title,
          subtitle: 'Quizzes and assignments',
          icon: Icons.school_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => _CourseAssessments(course: course),
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseAssessments extends StatelessWidget {
  const _CourseAssessments({required this.course});
  final LearningCourse course;
  @override
  Widget build(BuildContext context) {
    final repository = locator<AssessmentRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ActivityListCubit<RemoteQuiz>(
            (_) async =>
                ActivityPage(await repository.quizzes(course.id), 1, false),
          )..load(),
        ),
        BlocProvider(
          create: (_) => ActivityListCubit<RemoteAssignment>(
            (_) async =>
                ActivityPage(await repository.assignments(course.id), 1, false),
          )..load(),
        ),
      ],
      child: StudentDetailPage(
        title: 'Assessments',
        showSample: false,
        children: [
          Text(course.title, style: TextFontStyle.headline),
          const StatusBanner(
            title: 'Internet required',
            message:
                'Quiz attempts and assignment submissions are confirmed by the server.',
          ),
          _AssessmentSection<RemoteQuiz>(
            title: 'Quizzes',
            itemBuilder: (context, quiz) => StudentActionTile(
              title: quiz.title,
              subtitle:
                  '${quiz.questionCount} questions • ${quiz.attemptsLabel}${quiz.bestPercent == null ? '' : ' • Best ${quiz.bestPercent}%'}',
              icon: Icons.quiz_outlined,
              onTap: () async {
                final cubit = context.read<ActivityListCubit<RemoteQuiz>>();
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => LiveQuizScreen(id: quiz.id),
                  ),
                );
                if (!cubit.isClosed) await cubit.load();
              },
            ),
          ),
          _AssessmentSection<RemoteAssignment>(
            title: 'Assignments',
            itemBuilder: (context, assignment) => StudentActionTile(
              title: assignment.title,
              subtitle: assignment.submission?.graded == true
                  ? 'Graded • ${assignment.submission?.score ?? '—'}/${assignment.maxScore}'
                  : assignment.submission != null
                  ? 'Submitted'
                  : '${assignment.maxScore} points • Not submitted',
              icon: Icons.assignment_outlined,
              onTap: () async {
                final cubit = context
                    .read<ActivityListCubit<RemoteAssignment>>();
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => LiveAssignmentScreen(id: assignment.id),
                  ),
                );
                if (!cubit.isClosed) await cubit.load();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AssessmentSection<T> extends StatelessWidget {
  const _AssessmentSection({required this.title, required this.itemBuilder});
  final String title;
  final Widget Function(BuildContext, T) itemBuilder;
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ActivityListCubit<T>, ActivityListState<T>>(
    builder: (context, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextFontStyle.sectionTitle),
        if (state.error != null)
          StatusBanner(
            title: state.error!,
            tone: StatusTone.error,
            actionLabel: 'Retry',
            onAction: () => context.read<ActivityListCubit<T>>().load(),
          ),
        if (state.busy)
          const SkeletonCard(semanticLabel: 'Loading assessments'),
        if (!state.busy &&
            state.error == null &&
            state.page > 0 &&
            state.items.isEmpty)
          StatusBanner(
            title: 'No ${title.toLowerCase()} available yet',
            message:
                'This course does not currently have any ${title.toLowerCase()}.',
            actionLabel: 'Refresh',
            onAction: () => context.read<ActivityListCubit<T>>().load(),
          ),
        for (final item in state.items)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: itemBuilder(context, item),
          ),
      ],
    ),
  );
}
