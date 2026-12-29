import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../bloc/activity_list_cubit.dart';
import '../model/activity_page.dart';
import '../repository/student_activity_repository.dart';
import '../repository/learning_local_repository.dart';
import 'widgets/activity_editor.dart';
import 'widgets/activity_list_body.dart';
import 'widgets/student_detail_page.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({
    super.key,
    this.course,
    this.lesson,
    this.timestamp,
    this.lessonId,
    this.atSeconds,
  });
  final String? course, lesson, timestamp, lessonId;
  final int? atSeconds;

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<StudentActivityRepository>()) {
      return const StudentDetailPage(
        title: 'My notes',
        showSample: false,
        children: [StatusBanner(title: 'Notes unavailable')],
      );
    }
    return _NotesView(
      screen: this,
      repository: locator<StudentActivityRepository>(),
    );
  }
}

class _NotesView extends StatefulWidget {
  const _NotesView({required this.screen, required this.repository});
  final NotesScreen screen;
  final StudentActivityRepository repository;
  @override
  State<_NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends State<_NotesView> {
  final _search = TextEditingController();
  String _query = '';
  bool _openingEditor = false;
  late ActivityListCubit<RemoteNote> _cubit;
  @override
  void initState() {
    super.initState();
    _cubit = ActivityListCubit<RemoteNote>(
      (page) => widget.repository.notes(
        page,
        lessonId: widget.screen.lessonId,
        query: _query,
      ),
      readCache: () async {
        if (!locator.isRegistered<LearningLocalRepository>()) return null;
        final local = locator<LearningLocalRepository>();
        final session = local.sessionId;
        if (session == null) return null;
        return local.cachedNotes(
          session,
          lessonId: widget.screen.lessonId,
          query: _query,
        );
      },
    )..load();
  }

  @override
  void dispose() {
    _search.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _edit(RemoteNote? original) async {
    if (_openingEditor) return;
    _openingEditor = true;
    try {
      await _openEditor(original);
    } finally {
      _openingEditor = false;
    }
  }

  Future<void> _openEditor(RemoteNote? original) async {
    var note = original;
    if (original != null) {
      try {
        note = await widget.repository.note(original.id);
      } on ApiException catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(ApiFeedback.message(error))));
        }
        return;
      }
    }
    if (!mounted) return;
    final id = note?.id ?? StudentActivityRepository.newNoteId();
    final existing = note;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ActivityEditor(
          title: existing == null ? 'Add note' : 'Edit note',
          label: 'Note',
          initialBody: existing?.body ?? '',
          header: [
            if (widget.screen.lesson != null) widget.screen.lesson!,
            if (existing?.timestamp.isNotEmpty == true)
              'At ${existing!.timestamp}',
            if (existing == null && widget.screen.atSeconds != null)
              'At ${widget.screen.atSeconds! ~/ 60}:${(widget.screen.atSeconds! % 60).toString().padLeft(2, '0')}',
          ].join(' | '),
          save: (body, _) async {
            if (existing != null) {
              await widget.repository.updateNote(existing, body);
            } else {
              await widget.repository.createNote(
                id: id,
                lessonId: widget.screen.lessonId!,
                body: body,
                atSeconds: widget.screen.atSeconds,
              );
            }
          },
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Note saved.')));
      await _cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cubit,
    child: ActivityListBody<RemoteNote>(
      title: 'My notes',
      emptyMessage:
          'Open an enrolled lesson to add a note, or try another search.',
      icon: Icons.note_alt_outlined,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.screen.lesson != null)
            Text(widget.screen.lesson!, style: TextFontStyle.cardTitle),
          if (widget.screen.lessonId == null)
            const StatusBanner(
              title:
                  'To create a note, open any enrolled lesson and tap Lesson notes.',
            ),
          CustomTextField(
            label: 'Search notes',
            controller: _search,
            hint: 'Search note text',
            suffixIcon: IconButton(
              tooltip: 'Search',
              icon: const Icon(Icons.search),
              onPressed: () {
                if (_cubit.state.busy) return;
                _query = _search.text.trim();
                _cubit.load();
              },
            ),
            onFieldSubmitted: (value) {
              if (_cubit.state.busy) return;
              _query = value.trim();
              _cubit.load();
            },
          ),
        ],
      ),
      bottomBuilder: (_, state) => widget.screen.lessonId == null
          ? null
          : CustomButton(
              title: 'Add note',
              icon: Icons.add,
              onPressed: state.busy || state.cached ? null : () => _edit(null),
            ),
      itemBuilder: (context, note, busy) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    note.timestamp.isEmpty
                        ? 'Lesson note'
                        : 'At ${note.timestamp}',
                    style: TextFontStyle.cardTitle,
                  ),
                ),
                IconButton(
                  tooltip: 'Edit note',
                  onPressed: busy ? null : () => _edit(note),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Remove note',
                  onPressed: busy
                      ? null
                      : () async {
                          if (await confirmActivityDelete(
                            context,
                            'Delete this note?',
                          )) {
                            await _cubit.remove(
                              () => widget.repository.deleteNote(note.id),
                              (item) => item.id == note.id,
                              'Note deleted.',
                            );
                          }
                        },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Text(note.body),
            Text(
              'Updated ${note.updatedAt.toLocal().toString().split('.').first}',
              style: TextFontStyle.caption,
            ),
          ],
        ),
      ),
    ),
  );
}
