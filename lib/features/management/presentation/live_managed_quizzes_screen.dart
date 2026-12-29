import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/presentation/widgets/role_detail_page.dart';
import '../../student/bloc/activity_list_cubit.dart';
import '../../student/model/activity_page.dart';
import '../model/managed_quiz.dart';
import '../model/remote_management.dart';
import '../repository/managed_quiz_repository.dart';
import 'live_managed_quiz_editor.dart';

class LiveManagedQuizzesScreen extends StatelessWidget {
  const LiveManagedQuizzesScreen({
    super.key,
    required this.course,
    required this.role,
  });

  final ManagedCourseData course;
  final AppRole role;

  Future<void> _edit(BuildContext context, {ManagedQuiz? quiz}) async {
    final cubit = context.read<ActivityListCubit<ManagedQuiz>>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LiveManagedQuizEditor(course: course, quiz: quiz, role: role),
      ),
    );
    if (context.mounted && saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(quiz == null ? 'Quiz created.' : 'Quiz updated.'),
        ),
      );
    }
    await cubit.load();
  }

  Future<void> _delete(BuildContext context, ManagedQuiz quiz) async {
    final cubit = context.read<ActivityListCubit<ManagedQuiz>>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete quiz?'),
        content: Text('Permanently delete “${quiz.title}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await cubit.remove(
      () => locator<ManagedQuizRepository>().delete(course, quiz.id),
      (item) => item.id == quiz.id,
      'Quiz deleted.',
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ActivityListCubit<ManagedQuiz>(
      (_) async => ActivityPage(
        await locator<ManagedQuizRepository>().list(course),
        1,
        false,
      ),
    )..load(),
    child:
        BlocConsumer<
          ActivityListCubit<ManagedQuiz>,
          ActivityListState<ManagedQuiz>
        >(
          listenWhen: (_, state) => state.notice != null,
          listener: (context, state) => ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.notice!))),
          builder: (context, state) {
            final cubit = context.read<ActivityListCubit<ManagedQuiz>>();
            final verified =
                !state.busy && state.error == null && state.page > 0;
            return RoleDetailPage(
              role: role,
              title: 'Manage quizzes',
              sample: false,
              actions: [
                IconButton(
                  tooltip: 'Refresh quizzes',
                  onPressed: state.busy ? null : cubit.load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
              bottom: CustomButton(
                title: 'Create quiz',
                icon: Icons.add,
                onPressed: verified ? () => _edit(context) : null,
              ),
              children: [
                Text(course.title, style: TextFontStyle.headline),
                if (state.busy && state.items.isEmpty)
                  const SkeletonCard(semanticLabel: 'Loading quizzes'),
                if (state.error case final error?)
                  StatusBanner(
                    title: error,
                    tone: StatusTone.error,
                    actionLabel: 'Reload quizzes',
                    onAction: cubit.load,
                  ),
                if (verified && state.items.isEmpty)
                  const StateView(
                    title: 'No quizzes yet',
                    message: 'Create a quiz for this course.',
                    icon: Icons.quiz_outlined,
                  ),
                for (final quiz in state.items)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(quiz.title, style: TextFontStyle.cardTitle),
                        Text(
                          '${quiz.questionCount} questions · ${quiz.totalPoints} points',
                        ),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: verified
                                  ? () => _edit(context, quiz: quiz)
                                  : null,
                              child: const Text('Edit'),
                            ),
                            TextButton(
                              onPressed: verified
                                  ? () => Navigator.of(context).push<void>(
                                      MaterialPageRoute(
                                        builder: (_) => _QuizResults(
                                          course: course,
                                          quiz: quiz,
                                          role: role,
                                        ),
                                      ),
                                    )
                                  : null,
                              child: const Text('Results'),
                            ),
                            TextButton(
                              onPressed: verified
                                  ? () => _delete(context, quiz)
                                  : null,
                              child: const Text('Delete'),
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

class _QuizResults extends StatelessWidget {
  const _QuizResults({
    required this.course,
    required this.quiz,
    required this.role,
  });
  final ManagedCourseData course;
  final ManagedQuiz quiz;
  final AppRole role;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ActivityListCubit<ManagedQuizResult>(
      (page) => locator<ManagedQuizRepository>().results(course, quiz.id, page),
    )..load(),
    child:
        BlocBuilder<
          ActivityListCubit<ManagedQuizResult>,
          ActivityListState<ManagedQuizResult>
        >(
          builder: (context, state) {
            final cubit = context.read<ActivityListCubit<ManagedQuizResult>>();
            final dates = MaterialLocalizations.of(context);
            return RoleDetailPage(
              role: role,
              title: 'Quiz results',
              sample: false,
              actions: [
                IconButton(
                  tooltip: 'Refresh results',
                  onPressed: state.busy ? null : cubit.load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
              children: [
                Text(quiz.title, style: TextFontStyle.headline),
                if (state.busy && state.items.isEmpty)
                  const SkeletonCard(semanticLabel: 'Loading results'),
                if (state.error case final error?)
                  StatusBanner(
                    title: error,
                    tone: StatusTone.error,
                    actionLabel: 'Retry',
                    onAction: cubit.load,
                  ),
                if (!state.busy && state.error == null && state.items.isEmpty)
                  const StateView(
                    title: 'No attempts yet',
                    message:
                        'Attempts appear here when learners start this quiz.',
                    icon: Icons.insights_outlined,
                  ),
                for (final result in state.items)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(result.userName, style: TextFontStyle.cardTitle),
                        Text(result.submitted ? 'Submitted' : 'In progress'),
                        Text(
                          'Started ${dates.formatMediumDate(result.startedAt.toLocal())}',
                        ),
                        if (result.submittedAt case final date?)
                          Text(
                            'Submitted ${dates.formatMediumDate(date.toLocal())}',
                          ),
                        if (result.score case final score?)
                          Text('Score $score/${result.totalPoints}'),
                        if (result.percent case final percent?)
                          Text('$percent%'),
                        if (result.passed case final passed?)
                          Text(passed ? 'Passed' : 'Did not pass'),
                      ],
                    ),
                  ),
                if (state.hasNext)
                  CustomButton(
                    title: 'Load more',
                    isLoading: state.busy,
                    onPressed: state.busy ? null : () => cubit.load(more: true),
                  ),
              ],
            );
          },
        ),
  );
}
