import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../bloc/live_assignment_cubit.dart';
import '../model/remote_assessment.dart';
import '../repository/assessment_repository.dart';
import 'widgets/student_detail_page.dart';

class LiveAssignmentScreen extends StatelessWidget {
  const LiveAssignmentScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        LiveAssignmentCubit(locator<AssessmentRepository>(), id)..load(),
    child: const _AssignmentBody(),
  );
}

class _AssignmentBody extends StatefulWidget {
  const _AssignmentBody();
  @override
  State<_AssignmentBody> createState() => _AssignmentBodyState();
}

class _AssignmentBodyState extends State<_AssignmentBody> {
  final _text = TextEditingController();
  AssignmentAttachment? _file;
  String? _pickerError;
  String _original = '';
  bool _initialized = false;
  bool get _dirty => _text.text != _original || _file != null;

  Future<void> _pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'png',
          'jpg',
          'jpeg',
          'webp',
          'mp3',
          'wav',
          'm4a',
          'mp4',
          'mov',
          'zip',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'ppt',
          'pptx',
        ],
        withData: false,
      );
      if (!mounted || result == null) return;
      final file = result.files.single;
      if (file.path == null) {
        setState(
          () => _pickerError = 'This file is unavailable. Select another file.',
        );
        return;
      }
      setState(() {
        _file = AssignmentAttachment(
          path: file.path!,
          name: file.name,
          size: file.size,
        );
        _pickerError = null;
      });
    } on Object {
      if (mounted) {
        setState(
          () => _pickerError = 'Unable to select a file. Please try again.',
        );
      }
    }
  }

  Future<void> _submit(LiveAssignmentCubit cubit, bool replacing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(replacing ? 'Replace submission?' : 'Submit assignment?'),
        content: Text(
          replacing
              ? 'This replaces your previous text and attachment. Attach the file again if you want to keep it.'
              : 'Your answer will be sent to the instructor.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await cubit.submit(_text.text, _file);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<LiveAssignmentCubit, LiveAssignmentState>(
    listener: (context, state) {
      if (state.verified &&
          state.assignment != null &&
          (!_initialized ||
              state.notice != null ||
              !_dirty ||
              state.assignment!.submission?.graded == true)) {
        _initialized = true;
        _original = state.assignment!.submission?.text ?? '';
        _text.text = _original;
        if (state.notice != null ||
            state.assignment!.submission?.graded == true) {
          setState(() {
            _file = null;
            _pickerError = null;
          });
        }
      }
    },
    builder: (context, state) {
      final cubit = context.read<LiveAssignmentCubit>();
      final assignment = state.assignment;
      final submission = assignment?.submission;
      final editable =
          state.verified &&
          submission?.graded != true &&
          assignment != null &&
          !state.busy;
      return UnsavedDraftGuard(
        isDirty: () => _dirty || cubit.state.uploading,
        changes: _text,
        child: StudentDetailPage(
          title: 'Assignment',
          showSample: false,
          actions: [
            IconButton(
              onPressed: state.busy ? null : cubit.load,
              icon: const Icon(Icons.refresh),
              tooltip: 'Check submission status',
            ),
          ],
          bottom: assignment == null || submission?.graded == true
              ? null
              : ListenableBuilder(
                  listenable: _text,
                  builder: (context, _) => CustomButton(
                    title: state.uploading
                        ? 'Submitting…'
                        : submission == null
                        ? 'Submit assignment'
                        : 'Resubmit assignment',
                    isLoading: state.uploading,
                    onPressed:
                        editable &&
                            (_text.text.trim().isNotEmpty || _file != null) &&
                            (submission == null || _dirty)
                        ? () => _submit(cubit, submission != null)
                        : null,
                  ),
                ),
          children: [
            if (state.error != null)
              StatusBanner(
                title: state.error!,
                tone: StatusTone.error,
                actionLabel: 'Check status',
                onAction: state.busy ? null : cubit.load,
              ),
            if (state.notice != null)
              StatusBanner(title: state.notice!, tone: StatusTone.success),
            if (assignment == null && state.busy)
              const SkeletonCard(semanticLabel: 'Loading assignment'),
            if (assignment != null) ...[
              Text(assignment.title, style: TextFontStyle.headline),
              Text('Maximum score: ${assignment.maxScore}'),
              if (assignment.dueAt != null)
                Text(
                  'Due: ${MaterialLocalizations.of(context).formatMediumDate(assignment.dueAt!.toLocal())} ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(assignment.dueAt!.toLocal()))}',
                ),
              AppCard(child: Text(assignment.instructions)),
              if (submission != null) ...[
                StatusBanner(
                  title: submission.graded ? 'Graded' : 'Submitted',
                  message: submission.isLate
                      ? 'Submitted after the deadline.'
                      : 'Submission confirmed by server.',
                  tone: submission.isLate
                      ? StatusTone.warning
                      : StatusTone.success,
                ),
                if (submission.fileName != null)
                  Text('Submitted attachment: ${submission.fileName}'),
                if (submission.graded) ...[
                  Text(
                    'Score: ${submission.score ?? '—'} / ${assignment.maxScore}',
                    style: TextFontStyle.sectionTitle,
                  ),
                  if (submission.feedback?.isNotEmpty == true)
                    Text(submission.feedback!),
                  if (submission.text?.isNotEmpty == true)
                    Text(submission.text!),
                ],
              ],
              if (submission?.graded != true) ...[
                Text('Your answer', style: TextFontStyle.sectionTitle),
                TextField(
                  controller: _text,
                  enabled: editable,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    hintText: 'Write your answer',
                  ),
                ),
                if (_pickerError != null)
                  StatusBanner(title: _pickerError!, tone: StatusTone.error),
                if (_file != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.attach_file),
                    title: Text(_file!.name),
                    subtitle: Text(
                      '${(_file!.size / 1024).toStringAsFixed(1)} KB',
                    ),
                    trailing: IconButton(
                      onPressed: editable
                          ? () => setState(() => _file = null)
                          : null,
                      icon: const Icon(Icons.close),
                      tooltip: 'Remove attachment',
                    ),
                  ),
                CustomButton(
                  title: 'Choose attachment',
                  onPressed: editable ? _pick : null,
                  variant: CustomButtonVariant.secondary,
                  icon: Icons.attach_file,
                ),
                if (state.uploading) ...[
                  LinearProgressIndicator(value: state.progress),
                  const Text(
                    'Waiting for server confirmation. Keep this page open.',
                  ),
                ],
              ],
            ],
          ],
        ),
      );
    },
  );
}
