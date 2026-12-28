import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import 'package:flutter/services.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../management/model/management_sample.dart';
import '../model/instructor_models.dart';
import 'widgets/instructor_page.dart';

class AssessmentEditorScreen extends StatefulWidget {
  const AssessmentEditorScreen({
    super.key,
    this.assessment,
    this.course,
    this.initialType = TeachingAssessmentType.assignment,
  });
  final TeachingAssessment? assessment;
  final String? course;
  final TeachingAssessmentType initialType;
  @override
  State<AssessmentEditorScreen> createState() => _AssessmentEditorScreenState();
}

class _AssessmentEditorScreenState extends State<AssessmentEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _description, _marks, _duration;
  late TeachingAssessmentType _type;
  late String _course;
  final List<_QuestionDraft> _questions = [];

  @override
  void initState() {
    super.initState();
    final assessment = widget.assessment;
    _title = TextEditingController(text: assessment?.title);
    _description = TextEditingController(text: assessment?.description);
    _marks = TextEditingController(text: '${assessment?.maxMarks ?? 10}');
    _duration = TextEditingController(
      text: '${assessment?.durationMinutes ?? 15}',
    );
    _type = assessment?.type ?? widget.initialType;
    _course =
        assessment?.course ??
        widget.course ??
        ManagementSamples.instructorCourses.first.title;
    if (_type == TeachingAssessmentType.quiz) {
      _questions.add(_QuestionDraft());
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _marks.dispose();
    _duration.dispose();
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Required' : null;
  String? _positive(String? value) =>
      (int.tryParse(value ?? '') ?? 0) <= 0 ? 'Enter a positive number' : null;
  void _review() {
    if (!_form.currentState!.validate()) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review assessment draft'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_title.text.trim(), style: TextFontStyle.cardTitle),
              Text('$_course | ${_type.name}'),
              Text('${_marks.text} marks'),
              if (_type == TeachingAssessmentType.quiz)
                Text(
                  '${_questions.length} questions | ${_duration.text} minutes',
                ),
              const SizedBox(height: AppSizes.md),
              const Text('No official assessment has been created or updated.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue editing'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => UnsavedDraftGuard(
    isDirty: () =>
        _title.text != (widget.assessment?.title ?? '') ||
        _description.text != (widget.assessment?.description ?? '') ||
        _marks.text != '${widget.assessment?.maxMarks ?? 10}' ||
        _duration.text != '${widget.assessment?.durationMinutes ?? 15}' ||
        _type != (widget.assessment?.type ?? widget.initialType) ||
        _course !=
            (widget.assessment?.course ??
                widget.course ??
                ManagementSamples.instructorCourses.first.title) ||
        _questions.any(
          (question) =>
              question.prompt.text.isNotEmpty ||
              question.options.any((option) => option.text.isNotEmpty),
        ),
    changes: Listenable.merge([
      _title,
      _description,
      _marks,
      _duration,
      for (final question in _questions) ...[
        question.prompt,
        ...question.options,
      ],
    ]),
    child: InstructorPage(
      title: widget.assessment == null
          ? 'Create assessment'
          : 'Edit assessment',
      bottom: CustomButton(title: 'Review draft', onPressed: _review),
      children: [
        const StatusBanner(
          title: 'Draft editor',
          message:
              'Try the form before the real authoring API is integrated. This draft is not published or stored permanently.',
        ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _course,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Course'),
                items: ManagementSamples.instructorCourses
                    .map(
                      (course) => DropdownMenuItem(
                        value: course.title,
                        child: Text(
                          course.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: widget.course != null || widget.assessment != null
                    ? null
                    : (course) {
                        if (course != null) setState(() => _course = course);
                      },
              ),
              const SizedBox(height: AppSizes.lg),
              DropdownButtonFormField<TeachingAssessmentType>(
                initialValue: _type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Assessment type'),
                items: TeachingAssessmentType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(
                          type == TeachingAssessmentType.quiz
                              ? 'Quiz'
                              : 'Assignment',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: widget.assessment != null
                    ? null
                    : (type) {
                        if (type != null) {
                          setState(() {
                            _type = type;
                            if (type == TeachingAssessmentType.quiz &&
                                _questions.isEmpty) {
                              _questions.add(_QuestionDraft());
                            }
                          });
                        }
                      },
              ),
              const SizedBox(height: AppSizes.lg),
              CustomTextField(
                label: 'Title',
                controller: _title,
                validator: _required,
              ),
              const SizedBox(height: AppSizes.lg),
              CustomTextField(
                label: 'Instructions',
                controller: _description,
                maxLines: 4,
                validator: _required,
              ),
              const SizedBox(height: AppSizes.lg),
              CustomTextField(
                label: 'Maximum marks',
                controller: _marks,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _positive,
              ),
              if (_type == TeachingAssessmentType.quiz) ...[
                const SizedBox(height: AppSizes.lg),
                CustomTextField(
                  label: 'Duration (minutes)',
                  controller: _duration,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: _positive,
                ),
                const SizedBox(height: AppSizes.xxl),
                Text('Questions', style: TextFontStyle.sectionTitle),
                if (widget.assessment != null)
                  const StatusBanner(
                    title: 'Question editing preview',
                    message:
                        'Existing server questions are not loaded yet. These are new local question drafts.',
                  ),
                for (var i = 0; i < _questions.length; i++) ...[
                  const SizedBox(height: AppSizes.md),
                  AppCard(
                    key: ObjectKey(_questions[i]),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Question ${i + 1}',
                                style: TextFontStyle.cardTitle,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove question',
                              onPressed: _questions.length <= 1
                                  ? null
                                  : () {
                                      final removed = _questions[i];
                                      setState(() => _questions.removeAt(i));
                                      WidgetsBinding.instance
                                          .addPostFrameCallback(
                                            (_) => removed.dispose(),
                                          );
                                    },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                        CustomTextField(
                          label: 'Question',
                          controller: _questions[i].prompt,
                          validator: _required,
                          maxLines: 2,
                        ),
                        for (var j = 0; j < 4; j++) ...[
                          const SizedBox(height: AppSizes.md),
                          CustomTextField(
                            label: 'Option ${j + 1}',
                            controller: _questions[i].options[j],
                            validator: _required,
                          ),
                        ],
                        const SizedBox(height: AppSizes.md),
                        DropdownButtonFormField<int>(
                          key: ObjectKey(_questions[i]),
                          initialValue: _questions[i].correct,
                          decoration: const InputDecoration(
                            labelText: 'Correct option',
                          ),
                          items: List.generate(
                            4,
                            (index) => DropdownMenuItem(
                              value: index,
                              child: Text('Option ${index + 1}'),
                            ),
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _questions[i].correct = value);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSizes.md),
                CustomButton(
                  title: 'Add question',
                  icon: Icons.add,
                  variant: CustomButtonVariant.secondary,
                  onPressed: () =>
                      setState(() => _questions.add(_QuestionDraft())),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _QuestionDraft {
  final prompt = TextEditingController();
  final options = List.generate(4, (_) => TextEditingController());
  int correct = 0;
  void dispose() {
    prompt.dispose();
    for (final option in options) {
      option.dispose();
    }
  }
}
