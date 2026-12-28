import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/state_view.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../bloc/notes_cubit.dart';
import '../data/student_activity_samples.dart';
import '../data/student_ui_samples.dart';
import '../model/student_activity.dart';
import 'widgets/student_detail_page.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key, this.course, this.lesson, this.timestamp});
  final String? course, lesson, timestamp;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NotesCubit(
      StudentActivitySamples.notes
          .where(
            (note) =>
                (course == null || note.course == course) &&
                (lesson == null || note.lesson == lesson),
          )
          .toList(),
    ),
    child: _NotesView(course: course, lesson: lesson, timestamp: timestamp),
  );
}

class _NotesView extends StatefulWidget {
  const _NotesView({this.course, this.lesson, this.timestamp});
  final String? course, lesson, timestamp;
  @override
  State<_NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends State<_NotesView> {
  String query = '';
  Future<void> _edit(LearningNote? note) async {
    final cubit = context.read<NotesCubit>();
    final result = await Navigator.of(context).push<_NoteDraft>(
      MaterialPageRoute(
        builder: (_) => _NoteEditor(
          note: note,
          course: widget.course,
          lesson: widget.lesson,
          timestamp: widget.timestamp,
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (note == null) {
      cubit.add(
        course: result.course,
        lesson: result.lesson,
        text: result.body,
        timestamp: widget.timestamp,
      );
    } else {
      cubit.edit(note.id, result.body);
    }
  }

  Future<void> _remove(LearningNote note) async {
    final cubit = context.read<NotesCubit>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove draft note?'),
        content: const Text('This only changes the sample notes on this page.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (mounted && confirm == true) cubit.remove(note.id);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<NotesCubit, List<LearningNote>>(
    builder: (context, notes) {
      final term = query.trim().toLowerCase();
      final shown = notes
          .where(
            (note) => '${note.text} ${note.course} ${note.lesson}'
                .toLowerCase()
                .contains(term),
          )
          .toList();
      return UnsavedDraftGuard(
        isDirty: () => context.read<NotesCubit>().hasChanges,
        child: StudentDetailPage(
          title: 'My notes',
          bottom: CustomButton(
            title: 'Add note',
            icon: Icons.add,
            onPressed: () => _edit(null),
          ),
          children: [
            const StatusBanner(
              title: 'Local UI drafts',
              message:
                  'Changes are kept only on this page. Saving across sessions and syncing will be connected later.',
            ),
            if (widget.lesson != null)
              Text(widget.lesson!, style: TextFontStyle.headline),
            CustomTextField(
              label: 'Search notes',
              hint: 'Search lesson or note...',
              prefixIcon: const Icon(Icons.search),
              onChanged: (value) => setState(() => query = value),
            ),
            if (shown.isEmpty)
              const StateView(
                title: 'No notes found',
                message: 'Try another search or create a practice note.',
                icon: Icons.note_alt_outlined,
              ),
            for (final note in shown)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            note.course,
                            style: TextFontStyle.cardTitle,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit note',
                          onPressed: () => _edit(note),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Remove note',
                          onPressed: () => _remove(note),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    Text(
                      '${note.lesson}${note.timestamp == null ? '' : ' | ${note.timestamp}'}',
                      style: TextFontStyle.caption,
                    ),
                    const SizedBox(height: AppSizes.md),
                    Text(note.text, style: TextFontStyle.body),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _NoteDraft {
  const _NoteDraft(this.course, this.lesson, this.body);
  final String course, lesson, body;
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({this.note, this.course, this.lesson, this.timestamp});
  final LearningNote? note;
  final String? course, lesson, timestamp;
  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _body;
  late String _course;
  late String _lesson;
  @override
  void initState() {
    super.initState();
    _body = TextEditingController(text: widget.note?.text);
    _course =
        widget.note?.course ??
        widget.course ??
        StudentUiSamples.enrolled.first.title;
    _lesson = widget.note?.lesson ?? widget.lesson ?? _lessons.first;
  }

  List<String> get _lessons => StudentUiSamples.lessonsFor(
    StudentUiSamples.enrolled.firstWhere((course) => course.title == _course),
  ).map((lesson) => lesson.title).toList();
  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UnsavedDraftGuard(
    isDirty: () => _body.text != (widget.note?.text ?? ''),
    changes: _body,
    child: StudentDetailPage(
      title: widget.note == null ? 'Add note' : 'Edit note',
      bottom: CustomButton(
        title: 'Save page draft',
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(
              context,
              _NoteDraft(_course, _lesson, _body.text.trim()),
            );
          }
        },
      ),
      children: [
        const StatusBanner(
          title: 'Practice draft',
          message: 'This will not be uploaded or saved permanently.',
        ),
        if (widget.note == null && widget.course == null)
          DropdownButtonFormField<String>(
            initialValue: _course,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Course'),
            items: StudentUiSamples.enrolled
                .map(
                  (course) => DropdownMenuItem(
                    value: course.title,
                    child: Text(course.title, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _course = value;
                  _lesson = _lessons.first;
                });
              }
            },
          )
        else
          Text(_course, style: TextFontStyle.cardTitle),
        if (widget.note == null && widget.lesson == null)
          DropdownButtonFormField<String>(
            key: ValueKey(_course),
            initialValue: _lesson,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Lesson'),
            items: _lessons
                .map(
                  (lesson) => DropdownMenuItem(
                    value: lesson,
                    child: Text(lesson, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _lesson = value);
            },
          )
        else
          Text(_lesson, style: TextFontStyle.caption),
        if (widget.timestamp != null)
          Text('Timestamp: ${widget.timestamp}', style: TextFontStyle.caption),
        Form(
          key: _form,
          child: CustomTextField(
            label: 'Note',
            controller: _body,
            hint: 'What would you like to remember?',
            maxLines: 6,
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Enter a note' : null,
          ),
        ),
      ],
    ),
  );
}
