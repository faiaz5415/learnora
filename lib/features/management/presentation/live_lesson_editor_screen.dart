import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
import '../bloc/curriculum_cubits.dart';
import '../model/remote_management.dart';
import '../model/teaching_content.dart';
import '../repository/teaching_repository.dart';
import 'live_media_library_screen.dart';

class LiveLessonEditorScreen extends StatelessWidget {
  const LiveLessonEditorScreen({
    super.key,
    required this.course,
    required this.role,
    this.lessonId,
  });
  final ManagedCourseData course;
  final AppRole role;
  final String? lessonId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        LessonEditorCubit(locator<TeachingRepository>(), course.id, lessonId)
          ..load(),
    child: BlocConsumer<LessonEditorCubit, LessonEditorState>(
      listenWhen: (_, state) => state.saved,
      listener: (context, state) => Navigator.of(context).pop(state.lesson),
      builder: (context, state) {
        if (!state.ready) {
          return RoleDetailPage(
            role: role,
            sample: false,
            title: 'Edit lesson',
            children: [
              if (state.busy)
                const SkeletonCard(semanticLabel: 'Loading lesson'),
              if (state.error != null)
                StatusBanner(
                  title: state.error!,
                  tone: StatusTone.error,
                  actionLabel: 'Retry',
                  onAction: context.read<LessonEditorCubit>().load,
                ),
            ],
          );
        }
        return _LessonForm(
          course: course,
          role: role,
          initial: state.lesson,
          state: state,
        );
      },
    ),
  );
}

class _LessonForm extends StatefulWidget {
  const _LessonForm({
    required this.course,
    required this.role,
    required this.initial,
    required this.state,
  });
  final ManagedCourseData course;
  final AppRole role;
  final ManagedLesson? initial;
  final LessonEditorState state;
  @override
  State<_LessonForm> createState() => _LessonFormState();
}

class _LessonFormState extends State<_LessonForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _content = TextEditingController(
    text: widget.initial?.content ?? '',
  );
  late final _duration = TextEditingController(
    text: widget.initial?.durationSeconds?.toString() ?? '',
  );
  late TeachingContentType _type =
      widget.initial?.type ?? TeachingContentType.article;
  late bool _preview = widget.initial?.preview ?? false;
  late String? _mediaId = widget.initial?.mediaId;
  TeachingMedia? _selected;

  bool get _dirty =>
      _title.text != (widget.initial?.title ?? '') ||
      _content.text != (widget.initial?.content ?? '') ||
      _duration.text != (widget.initial?.durationSeconds?.toString() ?? '') ||
      _type != (widget.initial?.type ?? TeachingContentType.article) ||
      _preview != (widget.initial?.preview ?? false) ||
      _mediaId != widget.initial?.mediaId;

  MediaKind? get _kind => switch (_type) {
    TeachingContentType.video => MediaKind.video,
    TeachingContentType.audio => MediaKind.audio,
    TeachingContentType.pdf => MediaKind.pdf,
    TeachingContentType.article => null,
  };

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _chooseMedia() async {
    final kind = _kind;
    if (kind == null) return;
    final item = await Navigator.of(context).push<TeachingMedia>(
      MaterialPageRoute(
        builder: (_) =>
            LiveMediaLibraryScreen(role: widget.role, selectKind: kind),
      ),
    );
    if (!mounted || item == null || item.kind != kind) return;
    setState(() {
      _selected = item;
      _mediaId = item.id;
    });
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_kind != null && _mediaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a media file for this lesson.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final draft = LessonDraft(
      title: _title.text.trim(),
      type: _type,
      preview: _preview,
      content: _type == TeachingContentType.article
          ? _content.text.trim()
          : widget.initial?.type == _type
          ? widget.initial?.content
          : null,
      mediaId: _kind == null ? null : _mediaId,
      durationSeconds: _kind == null
          ? null
          : int.tryParse(_duration.text.trim()),
    );
    context.read<LessonEditorCubit>().save(draft);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return UnsavedDraftGuard(
      isDirty: () => !state.busy && !state.saved && _dirty,
      changes: Listenable.merge([_title, _content, _duration]),
      child: PopScope(
        canPop: !state.busy,
        child: RoleDetailPage(
          role: widget.role,
          sample: false,
          title: widget.initial == null ? 'Add lesson' : 'Edit lesson',
          bottom: CustomButton(
            title: 'Save lesson',
            isLoading: state.busy,
            onPressed: state.busy || state.blocked ? null : _save,
          ),
          children: [
            Text(widget.course.title, style: TextFontStyle.cardTitle),
            if (state.error != null)
              StatusBanner(
                title: state.error!,
                tone: StatusTone.error,
                message: state.blocked
                    ? 'Return to the curriculum and refresh before reopening this editor. The server may have changed.'
                    : null,
              ),
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomTextField(
                    label: 'Lesson title',
                    controller: _title,
                    enabled: !state.busy,
                    validator: (value) {
                      final text = (value ?? '').trim();
                      return text.isEmpty || text.length > 200
                          ? 'Enter a title between 1 and 200 characters'
                          : null;
                    },
                  ),
                  const SizedBox(height: AppSizes.md),
                  DropdownButtonFormField<TeachingContentType>(
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: 'Lesson type'),
                    items: TeachingContentType.values
                        .map(
                          (type) => DropdownMenuItem(
                            value: type,
                            child: Text(type.name.toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: state.busy
                        ? null
                        : (type) {
                            if (type == null || type == _type) return;
                            setState(() {
                              _type = type;
                              _selected = null;
                              _mediaId = null;
                              _duration.clear();
                            });
                          },
                  ),
                  const SizedBox(height: AppSizes.md),
                  if (_type == TeachingContentType.article)
                    CustomTextField(
                      label: 'Article content',
                      hint: 'Write the reading material',
                      controller: _content,
                      enabled: !state.busy,
                      maxLines: 8,
                      validator: (value) {
                        final text = (value ?? '').trim();
                        return text.isEmpty || text.length > 100000
                            ? 'Enter article content (up to 100000 characters)'
                            : null;
                      },
                    )
                  else ...[
                    Text(
                      _selected?.fileName ??
                          (_mediaId != null
                              ? 'Existing media attached'
                              : 'No media attached'),
                      style: TextFontStyle.bodyStrong,
                    ),
                    const SizedBox(height: AppSizes.sm),
                    CustomButton(
                      title: _mediaId == null
                          ? 'Choose or upload media'
                          : 'Replace media',
                      icon: Icons.attach_file,
                      variant: CustomButtonVariant.secondary,
                      onPressed: state.busy ? null : _chooseMedia,
                    ),
                    if (_selected?.kind == MediaKind.video &&
                        _selected?.processing == true)
                      const StatusBanner(
                        title: 'Video is processing',
                        message:
                            'Adaptive streaming may not be ready yet. Check media status before publishing.',
                      ),
                    const SizedBox(height: AppSizes.md),
                    if (_type != TeachingContentType.pdf)
                      CustomTextField(
                        label: 'Duration in seconds (optional)',
                        controller: _duration,
                        enabled: !state.busy,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) return null;
                          final seconds = int.tryParse(value!);
                          return seconds == null ||
                                  seconds < 0 ||
                                  seconds > 1000000
                              ? 'Enter a duration from 0 to 1000000'
                              : null;
                        },
                      ),
                  ],
                  const SizedBox(height: AppSizes.md),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Free preview'),
                    subtitle: const Text(
                      'Allow unenrolled learners to preview this lesson.',
                    ),
                    value: _preview,
                    onChanged: state.busy
                        ? null
                        : (value) => setState(() => _preview = value),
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
