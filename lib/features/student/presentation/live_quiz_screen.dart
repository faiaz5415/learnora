import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/data/session_store.dart';
import '../bloc/live_quiz_cubit.dart';
import '../repository/assessment_repository.dart';
import 'widgets/student_detail_page.dart';

class LiveQuizScreen extends StatelessWidget {
  const LiveQuizScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LiveQuizCubit(
      locator<AssessmentRepository>(),
      locator<SessionStore>(),
      id,
    )..load(),
    child: const _QuizBody(),
  );
}

class _QuizBody extends StatefulWidget {
  const _QuizBody();
  @override
  State<_QuizBody> createState() => _QuizBodyState();
}

class _QuizBodyState extends State<_QuizBody> {
  late final AppLifecycleListener _lifecycle;
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        final cubit = context.read<LiveQuizCubit>();
        if (cubit.state.attempt?.running == true) {
          cubit.checkStatus();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
  ) async =>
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
              child: const Text('Continue'),
            ),
          ],
        ),
      ) ==
      true;

  String _time(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LiveQuizCubit, LiveQuizState>(
    builder: (context, state) {
      final cubit = context.read<LiveQuizCubit>();
      final quiz = state.quiz;
      final attempt = state.attempt;
      final running = attempt?.running == true;
      final submitted = attempt?.submitted == true;
      final answered = state.answers.values.where((v) => v.isNotEmpty).length;
      return UnsavedDraftGuard(
        isDirty: () => cubit.state.dirty || cubit.state.saving,
        description:
            'Answers not confirmed by the server may be lost. Your attempt timer will continue.',
        child: StudentDetailPage(
          title: 'Quiz',
          showSample: false,
          bottom: quiz == null
              ? null
              : running
              ? CustomButton(
                  title: state.remaining == 0 ? 'Check result' : 'Submit quiz',
                  isLoading: state.busy,
                  onPressed: state.saving
                      ? null
                      : state.remaining == 0
                      ? cubit.checkStatus
                      : () async {
                          if (await _confirm(
                                context,
                                'Submit quiz?',
                                'You have answered $answered of ${attempt!.questions.length} questions. You cannot change answers after submitting.',
                              ) &&
                              context.mounted) {
                            await cubit.submit();
                          }
                        },
                )
              : CustomButton(
                  title: submitted
                      ? 'Start another attempt'
                      : 'Start or resume quiz',
                  isLoading: state.busy,
                  onPressed: () async {
                    if (await _confirm(
                          context,
                          'Start quiz?',
                          'The server timer keeps running even if you leave the app. Make sure you have a stable connection.',
                        ) &&
                        context.mounted) {
                      await cubit.start();
                    }
                  },
                ),
          children: [
            if (state.error != null)
              StatusBanner(
                title: state.error!,
                tone: StatusTone.error,
                actionLabel: state.busy || state.saving
                    ? null
                    : running
                    ? 'Check status'
                    : 'Retry',
                onAction: state.busy || state.saving
                    ? null
                    : running
                    ? cubit.checkStatus
                    : cubit.load,
              ),
            if (quiz == null && state.busy)
              const SkeletonCard(semanticLabel: 'Loading quiz'),
            if (quiz != null) ...[
              Text(quiz.title, style: TextFontStyle.headline),
              if (quiz.description.isNotEmpty) Text(quiz.description),
              Text(
                '${quiz.questionCount} questions • ${quiz.totalPoints} points • Pass ${quiz.passPercent}%',
              ),
              if (!running && !submitted) ...[
                Text(
                  quiz.timeLimitSeconds == null
                      ? 'No time limit'
                      : 'Time limit: ${_time(quiz.timeLimitSeconds!)}',
                ),
                Text('Attempts: ${quiz.attemptsLabel}'),
                if (quiz.bestPercent != null)
                  Text('Best score: ${quiz.bestPercent}%'),
              ],
            ],
            if (attempt != null && running) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.remaining != null)
                      Text(
                        'Time remaining: ${_time(state.remaining!)}',
                        style: TextFontStyle.sectionTitle,
                      ),
                    Text('$answered / ${attempt.questions.length} answered'),
                    const SizedBox(height: AppSizes.sm),
                    LinearProgressIndicator(
                      value: attempt.questions.isEmpty
                          ? 0
                          : answered / attempt.questions.length,
                    ),
                  ],
                ),
              ),
              if (state.remaining == 0)
                const StatusBanner(
                  title: 'Time is up',
                  message:
                      'Checking your server-saved answers and final result.',
                  tone: StatusTone.warning,
                )
              else if (state.saving)
                const StatusBanner(title: 'Saving answers…')
              else if (state.dirty)
                StatusBanner(
                  title: 'Answers not synced',
                  message: 'Keep this page open until your answers are saved.',
                  tone: StatusTone.warning,
                  actionLabel: 'Retry save',
                  onAction: cubit.save,
                )
              else
                const StatusBanner(
                  title: 'Answers synced',
                  tone: StatusTone.success,
                ),
            ],
            if (attempt != null && submitted)
              StatusBanner(
                title: attempt.passed == true
                    ? 'Quiz passed'
                    : 'Quiz completed',
                message:
                    'Score: ${attempt.score ?? '—'} / ${attempt.totalPoints ?? '—'} • ${attempt.percent ?? '—'}%',
                tone: attempt.passed == true
                    ? StatusTone.success
                    : StatusTone.info,
              ),
            if (attempt != null)
              for (final (index, question) in attempt.questions.indexed)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${index + 1}. ${question.text}',
                        style: TextFontStyle.bodyStrong,
                      ),
                      Text(
                        '${question.points} points • ${question.isMultiple ? 'Select all that apply' : 'Select one'}',
                        style: TextFontStyle.caption,
                      ),
                      for (final (optionIndex, option)
                          in question.options.indexed)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          selected:
                              state.answers[question.id]?.contains(
                                optionIndex,
                              ) ??
                              false,
                          leading: Icon(
                            question.isMultiple
                                ? (state.answers[question.id]?.contains(
                                            optionIndex,
                                          ) ==
                                          true
                                      ? Icons.check_box
                                      : Icons.check_box_outline_blank)
                                : (state.answers[question.id]?.contains(
                                            optionIndex,
                                          ) ==
                                          true
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked),
                          ),
                          title: Text(option),
                          subtitle:
                              submitted &&
                                  question.correct?.contains(optionIndex) ==
                                      true
                              ? const Text('Correct answer')
                              : null,
                          enabled: state.canAnswer,
                          onTap: state.canAnswer
                              ? () => cubit.select(question, optionIndex)
                              : null,
                        ),
                      if (submitted && question.explanation?.isNotEmpty == true)
                        Text(
                          question.explanation!,
                          style: TextFontStyle.caption,
                        ),
                    ],
                  ),
                ),
          ],
        ),
      );
    },
  );
}
