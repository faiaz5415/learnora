import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import 'package:flutter/services.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../model/instructor_models.dart';
import 'widgets/instructor_page.dart';

class SubmissionReviewScreen extends StatefulWidget {
  const SubmissionReviewScreen({
    super.key,
    required this.assessment,
    required this.submission,
  });
  final TeachingAssessment assessment;
  final TeachingSubmission submission;
  @override
  State<SubmissionReviewScreen> createState() => _SubmissionReviewScreenState();
}

class _SubmissionReviewScreenState extends State<SubmissionReviewScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _grade, _feedback;
  @override
  void initState() {
    super.initState();
    _grade = TextEditingController(text: widget.submission.grade?.toString());
    _feedback = TextEditingController(text: widget.submission.feedback);
  }

  @override
  void dispose() {
    _grade.dispose();
    _feedback.dispose();
    super.dispose();
  }

  void _review() {
    if (!_form.currentState!.validate()) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review grade draft'),
        content: Text(
          'Proposed mark: ${_grade.text}/${widget.assessment.maxMarks}\n\nThe learner will not receive these marks or feedback until the grade API is connected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to review'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final submission = widget.submission;
    final assessment = widget.assessment;
    return UnsavedDraftGuard(
      isDirty: () =>
          _grade.text != (widget.submission.grade?.toString() ?? '') ||
          _feedback.text != (widget.submission.feedback ?? ''),
      changes: Listenable.merge([_grade, _feedback]),
      child: InstructorPage(
        title: 'Submission review',
        bottom: CustomButton(title: 'Review grade draft', onPressed: _review),
        children: [
          Text(assessment.title, style: TextFontStyle.headline),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(submission.name, style: TextFontStyle.cardTitle),
                Text(
                  'Submitted ${submission.date}',
                  style: TextFontStyle.caption,
                ),
                const SizedBox(height: AppSizes.sm),
                Wrap(
                  spacing: AppSizes.sm,
                  runSpacing: AppSizes.sm,
                  children: [
                    StatusChip(
                      label: submission.grade == null
                          ? 'Awaiting grade'
                          : 'Sample grade: ${submission.grade}/${assessment.maxMarks}',
                      tone: submission.grade == null
                          ? StatusTone.warning
                          : StatusTone.success,
                    ),
                    if (submission.late)
                      const StatusChip(label: 'Late', tone: StatusTone.warning),
                  ],
                ),
                const Divider(height: 24),
                Text('Submission', style: TextFontStyle.sectionTitle),
                const SizedBox(height: AppSizes.sm),
                Text(submission.answer, style: TextFontStyle.body),
              ],
            ),
          ),
          const StatusBanner(
            title: 'Draft grading only',
            message:
                'Review the sample answer and enter feedback. No real grade will be sent.',
          ),
          Form(
            key: _form,
            child: Column(
              children: [
                CustomTextField(
                  label: 'Marks (out of ${assessment.maxMarks})',
                  controller: _grade,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    final mark = int.tryParse(value ?? '');
                    if (mark == null ||
                        mark < 0 ||
                        mark > assessment.maxMarks) {
                      return 'Enter a mark between 0 and ${assessment.maxMarks}';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.lg),
                CustomTextField(
                  label: 'Feedback',
                  controller: _feedback,
                  maxLines: 5,
                  hint: 'Give helpful, actionable feedback',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
