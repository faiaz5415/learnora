import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../common_widgets/custom_button.dart';
import '../../../../common_widgets/custom_text_field.dart';
import '../../../../common_widgets/status_banner.dart';
import '../../../../common_widgets/unsaved_draft_guard.dart';
import '../../bloc/activity_editor_cubit.dart';
import 'student_detail_page.dart';

class ActivityEditor extends StatelessWidget {
  const ActivityEditor({
    super.key,
    required this.title,
    required this.label,
    required this.initialBody,
    required this.save,
    this.initialRating,
    this.header,
    this.bodyRequired = true,
  });
  final String title, label, initialBody;
  final int? initialRating;
  final String? header;
  final bool bodyRequired;
  final Future<void> Function(String body, int? rating) save;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ActivityEditorCubit(),
    child: _EditorView(editor: this),
  );
}

class _EditorView extends StatefulWidget {
  const _EditorView({required this.editor});
  final ActivityEditor editor;
  @override
  State<_EditorView> createState() => _EditorViewState();
}

class _EditorViewState extends State<_EditorView> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _body;
  int? _rating;
  @override
  void initState() {
    super.initState();
    _body = TextEditingController(text: widget.editor.initialBody);
    _rating = widget.editor.initialRating;
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ActivityEditorCubit, ActivityEditorState>(
        listener: (context, state) {
          if (state.saved) Navigator.of(context).pop(true);
        },
        builder: (context, state) => UnsavedDraftGuard(
          isDirty: () =>
              !state.saved &&
              (_body.text != widget.editor.initialBody ||
                  _rating != widget.editor.initialRating),
          changes: _body,
          child: StudentDetailPage(
            title: widget.editor.title,
            showSample: false,
            bottom: CustomButton(
              title: 'Save',
              isLoading: state.busy,
              onPressed: _rating == 0
                  ? null
                  : () {
                      if (_form.currentState!.validate()) {
                        final body = _body.text.trim();
                        final rating = _rating;
                        context.read<ActivityEditorCubit>().save(
                          () => widget.editor.save(body, rating),
                        );
                      }
                    },
            ),
            children: [
              if (widget.editor.header?.isNotEmpty == true)
                Text(widget.editor.header!),
              if (state.error != null)
                StatusBanner(title: state.error!, tone: StatusTone.error),
              if (_rating != null)
                Text(_rating == 0 ? 'Choose a rating' : '$_rating out of 5'),
              if (_rating != null)
                Wrap(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        tooltip: '$i stars',
                        onPressed: state.busy
                            ? null
                            : () => setState(() => _rating = i),
                        icon: Icon(
                          i <= _rating!
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                        ),
                      ),
                  ],
                ),
              Form(
                key: _form,
                child: CustomTextField(
                  controller: _body,
                  label: widget.editor.label,
                  maxLines: 6,
                  enabled: !state.busy,
                  validator: (value) =>
                      widget.editor.bodyRequired && (value ?? '').trim().isEmpty
                      ? 'Enter ${widget.editor.label.toLowerCase()}'
                      : null,
                ),
              ),
              const Text('Changes are saved to your account when connected.'),
            ],
          ),
        ),
      );
}
