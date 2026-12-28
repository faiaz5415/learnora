import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../bloc/practice_quiz_cubit.dart';
import '../model/assessment.dart';
import 'widgets/student_detail_page.dart';

class PracticeQuizScreen extends StatelessWidget {
  const PracticeQuizScreen({super.key, required this.quiz});
  final PracticeQuiz quiz;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PracticeQuizCubit(quiz),
    child: _QuizFlow(quiz: quiz),
  );
}

class _QuizFlow extends StatefulWidget {
  const _QuizFlow({required this.quiz});
  final PracticeQuiz quiz;
  @override
  State<_QuizFlow> createState() => _QuizFlowState();
}

class _QuizFlowState extends State<_QuizFlow> {
  bool started = false;
  bool review = false;

  Future<void> _confirmFinish(BuildContext context) async {
    final cubit = context.read<PracticeQuizCubit>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finish practice?'),
        content: const Text(
          'This calculates a local practice result only. No official attempt will be submitted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep reviewing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Finish practice'),
          ),
        ],
      ),
    );
    if (mounted && confirm == true) cubit.finish();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PracticeQuizCubit, PracticeQuizState>(
    builder: (context, state) {
      final cubit = context.read<PracticeQuizCubit>();
      final quiz = widget.quiz;
      final count = quiz.questions.length;
      if (!started) {
        return StudentDetailPage(
          title: 'Quiz overview',
          bottom: CustomButton(
            title: 'Start practice',
            onPressed: () => setState(() => started = true),
          ),
          children: [
            const Center(
              child: CircleAvatar(
                radius: 42,
                backgroundColor: AppColors.primarySoft,
                child: Icon(
                  Icons.quiz_outlined,
                  color: AppColors.primary,
                  size: 42,
                ),
              ),
            ),
            Text(
              quiz.title,
              style: TextFontStyle.headline,
              textAlign: TextAlign.center,
            ),
            Text(
              quiz.course,
              style: TextFontStyle.caption,
              textAlign: TextAlign.center,
            ),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.list_alt),
                    title: const Text('Questions'),
                    trailing: Text('$count'),
                  ),
                  const ListTile(
                    leading: Icon(Icons.wifi_off),
                    title: Text('Local practice'),
                    subtitle: Text('No official attempt or timer'),
                  ),
                ],
              ),
            ),
            const StatusBanner(
              title: 'Practice mode',
              message:
                  'Official timed quizzes will use the server clock and server-saved answers. Practice answers are only kept while this screen is open.',
            ),
          ],
        );
      }
      if (state.finished) {
        return StudentDetailPage(
          title: 'Practice result',
          bottom: CustomButton(
            title: 'Try again',
            onPressed: () {
              setState(() => review = false);
              cubit.restart();
            },
          ),
          children: [
            AppCard(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: AppColors.primarySoft,
                    child: Text(
                      '${(cubit.score / count * 100).round()}%',
                      style: TextFontStyle.display.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  Text(
                    '${cubit.score} of $count correct',
                    style: TextFontStyle.headline,
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text('Local practice score', style: TextFontStyle.caption),
                ],
              ),
            ),
            const StatusBanner(
              title: 'Not an official result',
              message: 'Your score has not been sent to the backend.',
            ),
            Text('Answer review', style: TextFontStyle.sectionTitle),
            for (var i = 0; i < count; i++)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. ${quiz.questions[i].prompt}',
                      style: TextFontStyle.bodyStrong,
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      'Your answer: ${quiz.questions[i].options[state.answers[i]!]}',
                      style: TextFontStyle.body.copyWith(
                        color:
                            state.answers[i] == quiz.questions[i].correctIndex
                            ? AppColors.success
                            : AppColors.error,
                      ),
                    ),
                    Text(
                      'Correct answer: ${quiz.questions[i].options[quiz.questions[i].correctIndex]}',
                      style: TextFontStyle.body,
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      quiz.questions[i].explanation,
                      style: TextFontStyle.caption,
                    ),
                  ],
                ),
              ),
          ],
        );
      }
      if (review) {
        return UnsavedDraftGuard(
          isDirty: () => state.answers.isNotEmpty,
          child: StudentDetailPage(
            title: 'Review answers',
            bottom: CustomButton(
              title: 'Finish practice',
              onPressed: state.answers.length == count
                  ? () => _confirmFinish(context)
                  : null,
            ),
            children: [
              Text(
                '${state.answers.length} of $count answered',
                style: TextFontStyle.headline,
              ),
              const StatusBanner(
                title: 'Check your answers',
                message: 'Tap any question to make a change.',
              ),
              for (var i = 0; i < count; i++)
                AppCard(
                  onTap: () {
                    cubit.goTo(i);
                    setState(() => review = false);
                  },
                  child: Row(
                    children: [
                      Icon(
                        state.answers.containsKey(i)
                            ? Icons.check_circle_outline
                            : Icons.radio_button_unchecked,
                        color: state.answers.containsKey(i)
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Text(
                          'Question ${i + 1}: ${quiz.questions[i].prompt}',
                          style: TextFontStyle.body,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
            ],
          ),
        );
      }
      final question = quiz.questions[state.index];
      return UnsavedDraftGuard(
        isDirty: () => state.answers.isNotEmpty,
        child: StudentDetailPage(
          key: ValueKey(state.index),
          title: 'Practice quiz',
          bottom: Row(
            children: [
              Expanded(
                child: CustomButton(
                  title: 'Previous',
                  variant: CustomButtonVariant.secondary,
                  onPressed: state.index > 0
                      ? () => cubit.goTo(state.index - 1)
                      : null,
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: CustomButton(
                  title: state.index == count - 1 ? 'Review' : 'Next',
                  onPressed: () {
                    if (state.index == count - 1) {
                      setState(() => review = true);
                    } else {
                      cubit.goTo(state.index + 1);
                    }
                  },
                ),
              ),
            ],
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Question ${state.index + 1} of $count',
                    style: TextFontStyle.bodyStrong,
                  ),
                ),
                Text(
                  '${state.answers.length} answered',
                  style: TextFontStyle.caption,
                ),
              ],
            ),
            LinearProgressIndicator(
              value: state.answers.length / count,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            Text(question.prompt, style: TextFontStyle.headline),
            for (var i = 0; i < question.options.length; i++)
              _QuizOption(
                label: question.options[i],
                index: i,
                selected: state.answers[state.index] == i,
                onTap: () => cubit.choose(i),
              ),
            TextButton(
              onPressed: () => setState(() => review = true),
              child: const Text('Review all questions'),
            ),
          ],
        ),
      );
    },
  );
}

class _QuizOption extends StatelessWidget {
  const _QuizOption({
    required this.label,
    required this.index,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.lg),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: selected
                    ? AppColors.primary
                    : AppColors.background,
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextFontStyle.bodyStrong.copyWith(
                    color: selected ? AppColors.surface : AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(child: Text(label, style: TextFontStyle.body)),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    ),
  );
}
