import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/presentation/widgets/role_detail_page.dart';
import '../bloc/managed_quiz_editor_cubit.dart';
import '../model/managed_quiz.dart';
import '../model/remote_management.dart';

class LiveManagedQuizEditor extends StatelessWidget {
  const LiveManagedQuizEditor({
    super.key,
    required this.course,
    required this.role,
    this.quiz,
  });
  final ManagedCourseData course;
  final AppRole role;
  final ManagedQuiz? quiz;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ManagedQuizEditorCubit(locator(), course, quiz)..load(),
    child: BlocConsumer<ManagedQuizEditorCubit, ManagedQuizEditorState>(
      listenWhen: (_, state) => state.saved,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) {
        if (state.questions case final questions?) {
          return _QuizForm(
            role: role,
            quiz: quiz,
            questions: questions,
            state: state,
          );
        }
        return RoleDetailPage(
          role: role,
          title: 'Edit quiz',
          sample: false,
          children: [
            if (state.busy)
              const SkeletonCard(semanticLabel: 'Loading quiz questions'),
            if (state.error case final error?)
              StatusBanner(
                title: error,
                tone: StatusTone.error,
                actionLabel: 'Retry',
                onAction: context.read<ManagedQuizEditorCubit>().load,
              ),
          ],
        );
      },
    ),
  );
}

class _Option {
  _Option([String value = '', this.correct = false])
    : text = TextEditingController(text: value);
  final TextEditingController text;
  bool correct;
}

class _Question {
  _Question([ManagedQuizQuestion? initial])
    : text = TextEditingController(text: initial?.text),
      explanation = TextEditingController(text: initial?.explanation),
      points = TextEditingController(text: (initial?.points ?? 1).toString()),
      options = initial == null
          ? [_Option(), _Option()]
          : [
              for (var i = 0; i < initial.options.length; i++)
                _Option(initial.options[i], initial.correct.contains(i)),
            ];

  final TextEditingController text, explanation, points;
  final List<_Option> options;

  ManagedQuizQuestion toQuestion() => ManagedQuizQuestion(
    text: text.text.trim(),
    explanation: explanation.text.trim(),
    points: int.parse(points.text.trim()),
    options: options.map((option) => option.text.text.trim()).toList(),
    correct: [
      for (var index = 0; index < options.length; index++)
        if (options[index].correct) index,
    ],
  );

  void dispose() {
    text.dispose();
    explanation.dispose();
    points.dispose();
    for (final option in options) {
      option.text.dispose();
    }
  }
}

class _QuizForm extends StatefulWidget {
  const _QuizForm({
    required this.role,
    required this.quiz,
    required this.questions,
    required this.state,
  });
  final AppRole role;
  final ManagedQuiz? quiz;
  final List<ManagedQuizQuestion> questions;
  final ManagedQuizEditorState state;

  @override
  State<_QuizForm> createState() => _QuizFormState();
}

class _QuizFormState extends State<_QuizForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.quiz?.title);
  late final _description = TextEditingController(
    text: widget.quiz?.description,
  );
  late final _time = TextEditingController(
    text: widget.quiz?.timeLimitSeconds?.toString(),
  );
  late final _attempts = TextEditingController(
    text: widget.quiz?.maxAttempts?.toString(),
  );
  late final _pass = TextEditingController(
    text: (widget.quiz?.passPercent ?? 60).toString(),
  );
  late final _questions = widget.questions.isEmpty
      ? [_Question()]
      : widget.questions.map(_Question.new).toList();
  bool _dirty = false;
  String? _questionError;

  @override
  void dispose() {
    for (final controller in [_title, _description, _time, _attempts, _pass]) {
      controller.dispose();
    }
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  String? _length(String? value, int max, {bool required = false}) {
    final length = value?.trim().length ?? 0;
    if (required && length == 0) return 'This field is required.';
    return length > max ? 'Enter up to $max characters.' : null;
  }

  Widget _number(
    String label,
    TextEditingController controller,
    int min,
    int max, {
    bool optional = false,
  }) => CustomTextField(
    label: label,
    controller: controller,
    enabled: !widget.state.busy,
    keyboardType: TextInputType.number,
    validator: (value) {
      final text = value?.trim() ?? '';
      if (optional && text.isEmpty) return null;
      final number = int.tryParse(text, radix: 10);
      return number == null || number < min || number > max
          ? 'Enter a whole number from $min to $max.'
          : null;
    },
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final questions = _questions
        .map((question) => question.toQuestion())
        .toList();
    final missing = questions.indexWhere(
      (question) => question.correct.isEmpty,
    );
    if (missing >= 0) {
      setState(
        () => _questionError =
            'Select at least one correct option for question ${missing + 1}.',
      );
      return;
    }
    setState(() => _questionError = null);
    final changed =
        jsonEncode(questions.map((q) => q.toJson()).toList()) !=
        jsonEncode(widget.questions.map((q) => q.toJson()).toList());
    if (widget.quiz != null && changed) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Replace quiz questions?'),
          content: const Text(
            'Saving sends the full question set and answer key to the server.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    FocusScope.of(context).unfocus();
    await context.read<ManagedQuizEditorCubit>().save(
      ManagedQuizDraft(
        title: _title.text.trim(),
        description: _description.text.trim(),
        timeLimitSeconds: int.tryParse(_time.text.trim(), radix: 10),
        passPercent: int.parse(_pass.text.trim(), radix: 10),
        maxAttempts: int.tryParse(_attempts.text.trim(), radix: 10),
        questions: widget.quiz == null || changed ? questions : null,
      ),
    );
  }

  Widget _questionCard(_Question question, int index) {
    final enabled = !widget.state.busy;
    return AppCard(
      key: ObjectKey(question),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Question ${index + 1}',
                  style: TextFontStyle.cardTitle,
                ),
              ),
              IconButton(
                tooltip: 'Remove question',
                onPressed: enabled && _questions.length > 1
                    ? () {
                        setState(() {
                          _questions.remove(question);
                          _dirty = true;
                        });
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => question.dispose(),
                        );
                      }
                    : null,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          CustomTextField(
            label: 'Question',
            controller: question.text,
            enabled: enabled,
            maxLines: 3,
            validator: (value) => _length(value, 2000, required: true),
          ),
          const SizedBox(height: AppSizes.md),
          for (final (optionIndex, option) in question.options.indexed)
            Column(
              key: ObjectKey(option),
              children: [
                CustomTextField(
                  label: 'Option ${optionIndex + 1}',
                  controller: option.text,
                  enabled: enabled,
                  validator: (value) => _length(value, 500, required: true),
                ),
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Correct answer'),
                        value: option.correct,
                        onChanged: enabled
                            ? (value) {
                                setState(() {
                                  option.correct = value ?? false;
                                  _dirty = true;
                                });
                              }
                            : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove option ${optionIndex + 1}',
                      onPressed: enabled && question.options.length > 2
                          ? () {
                              setState(() {
                                question.options.remove(option);
                                _dirty = true;
                              });
                              WidgetsBinding.instance.addPostFrameCallback(
                                (_) => option.text.dispose(),
                              );
                            }
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          TextButton(
            onPressed: enabled && question.options.length < 10
                ? () {
                    setState(() {
                      question.options.add(_Option());
                      _dirty = true;
                    });
                  }
                : null,
            child: const Text('Add option'),
          ),
          _number('Points', question.points, 1, 100),
          const SizedBox(height: AppSizes.md),
          CustomTextField(
            label: 'Explanation (optional)',
            controller: question.explanation,
            enabled: enabled,
            maxLines: 2,
            validator: (value) => _length(value, 2000),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return UnsavedDraftGuard(
      isDirty: () => _dirty && !state.busy && !state.saved,
      child: PopScope(
        canPop: !state.busy,
        child: RoleDetailPage(
          role: widget.role,
          title: widget.quiz == null ? 'Create quiz' : 'Edit quiz',
          sample: false,
          bottom: CustomButton(
            title: 'Save quiz',
            isLoading: state.busy,
            onPressed:
                state.busy || state.blocked || (widget.quiz != null && !_dirty)
                ? null
                : _save,
          ),
          children: [
            if (state.error case final error?)
              StatusBanner(
                title: error,
                tone: StatusTone.error,
                message: state.blocked
                    ? 'Return to the quiz list and refresh before trying again.'
                    : null,
              ),
            if (_questionError case final error?)
              StatusBanner(title: error, tone: StatusTone.error),
            Form(
              key: _form,
              onChanged: _markDirty,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSizes.md,
                children: [
                  CustomTextField(
                    label: 'Quiz title',
                    controller: _title,
                    enabled: !state.busy,
                    validator: (value) => _length(value, 200, required: true),
                  ),
                  CustomTextField(
                    label: 'Description (optional)',
                    controller: _description,
                    enabled: !state.busy,
                    maxLines: 3,
                    validator: (value) => _length(value, 5000),
                  ),
                  _number(
                    'Time limit in seconds (optional)',
                    _time,
                    10,
                    86400,
                    optional: true,
                  ),
                  _number('Passing percentage', _pass, 0, 100),
                  _number(
                    'Attempt limit (optional)',
                    _attempts,
                    1,
                    100,
                    optional: true,
                  ),
                  for (final (index, question) in _questions.indexed)
                    _questionCard(question, index),
                  CustomButton(
                    title: 'Add question',
                    icon: Icons.add,
                    variant: CustomButtonVariant.secondary,
                    onPressed: !state.busy && _questions.length < 200
                        ? () {
                            setState(() {
                              _questions.add(_Question());
                              _dirty = true;
                            });
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
