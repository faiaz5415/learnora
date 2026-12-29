import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../constants/app_sizes.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/presentation/widgets/role_detail_page.dart';
import '../bloc/management_cubits.dart';
import '../model/remote_management.dart';
import '../model/teaching_content.dart';
import '../repository/management_repository.dart';
import 'live_media_library_screen.dart';

class LiveCourseEditorScreen extends StatefulWidget {
  const LiveCourseEditorScreen({super.key, required this.actor, this.initial});
  final AuthUser actor;
  final ManagedCourseData? initial;
  @override
  State<LiveCourseEditorScreen> createState() => _LiveCourseEditorScreenState();
}

class _LiveCourseEditorScreenState extends State<LiveCourseEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _description = TextEditingController(
    text: widget.initial?.description ?? '',
  );
  late final _category = TextEditingController(
    text: widget.initial?.category ?? '',
  );
  late final _price = TextEditingController(
    text: '${widget.initial?.price ?? 0}',
  );
  late final _thumbnail = TextEditingController(
    text: widget.initial?.thumbnailUrl ?? '',
  );
  late String _level = widget.initial?.level ?? 'beginner';
  bool _saved = false;
  TeachingMedia? _selectedThumbnail;

  bool get _dirty =>
      !_saved &&
      (_title.text != (widget.initial?.title ?? '') ||
          _description.text != (widget.initial?.description ?? '') ||
          _category.text != (widget.initial?.category ?? '') ||
          _price.text != '${widget.initial?.price ?? 0}' ||
          _thumbnail.text != (widget.initial?.thumbnailUrl ?? '') ||
          _level != (widget.initial?.level ?? 'beginner'));

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _category.dispose();
    _price.dispose();
    _thumbnail.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'This field is required' : null;

  Future<void> _selectThumbnail() async {
    final image = await Navigator.of(context).push<TeachingMedia>(
      MaterialPageRoute(
        builder: (_) => LiveMediaLibraryScreen(
          role: widget.actor.role,
          selectKind: MediaKind.image,
        ),
      ),
    );
    if (!mounted || image == null || image.kind != MediaKind.image) return;
    setState(() {
      _selectedThumbnail = image;
      _thumbnail.text = image.path;
    });
  }

  void _save(BuildContext context) {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final thumb = _thumbnail.text.trim();
    context.read<CourseEditorCubit>().save(
      CourseDraft(
        title: _title.text.trim(),
        description: _description.text.trim(),
        category: _category.text.trim(),
        level: _level,
        price: int.parse(_price.text),
        thumbnail: thumb.isEmpty || thumb == widget.initial?.thumbnailUrl
            ? null
            : thumb,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        CourseEditorCubit(locator<ManagementRepository>(), widget.initial),
    child: BlocConsumer<CourseEditorCubit, CourseEditorState>(
      listener: (context, state) {
        final saved = state.saved;
        if (saved != null) {
          _saved = true;
          Navigator.of(context).pop(saved);
        }
      },
      builder: (context, state) => UnsavedDraftGuard(
        isDirty: () => !state.busy && _dirty,
        changes: Listenable.merge([
          _title,
          _description,
          _category,
          _price,
          _thumbnail,
        ]),
        child: PopScope(
          canPop: !state.busy,
          child: RoleDetailPage(
            sample: false,
            role: widget.actor.role,
            title: widget.initial == null ? 'Create course' : 'Edit course',
            bottom: CustomButton(
              title: widget.initial == null ? 'Create draft' : 'Save changes',
              isLoading: state.busy,
              onPressed: state.busy || state.conflict || state.outcomeUnknown
                  ? null
                  : () => _save(context),
            ),
            children: [
              if (state.error != null)
                StatusBanner(
                  title: state.error!,
                  tone: StatusTone.error,
                  message: state.outcomeUnknown
                      ? 'The save outcome is unknown. Return to the course list and refresh before trying again.'
                      : state.conflict
                      ? 'Another device changed the course. Return to the course and reopen the editor to use the latest revision.'
                      : null,
                ),
              if (widget.initial == null)
                const StatusBanner(
                  title: 'Draft course',
                  message: 'Save a draft first. Add lessons before publishing.',
                ),
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomTextField(
                      label: 'Course title',
                      controller: _title,
                      enabled: !state.busy,
                      validator: _required,
                    ),
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Description',
                      controller: _description,
                      enabled: !state.busy,
                      maxLines: 5,
                    ),
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Category',
                      controller: _category,
                      enabled: !state.busy,
                      validator: _required,
                    ),
                    const SizedBox(height: AppSizes.md),
                    DropdownButtonFormField<String>(
                      initialValue: _level,
                      decoration: const InputDecoration(labelText: 'Level'),
                      items: const [
                        DropdownMenuItem(
                          value: 'beginner',
                          child: Text('Beginner'),
                        ),
                        DropdownMenuItem(
                          value: 'intermediate',
                          child: Text('Intermediate'),
                        ),
                        DropdownMenuItem(
                          value: 'advanced',
                          child: Text('Advanced'),
                        ),
                      ],
                      onChanged: state.busy
                          ? null
                          : (level) {
                              if (level != null) {
                                setState(() => _level = level);
                              }
                            },
                    ),
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Price (BDT)',
                      controller: _price,
                      enabled: !state.busy,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (value) {
                        final price = int.tryParse(value ?? '');
                        return price == null || price < 0 || price > 500000
                            ? 'Enter a price from 0 to 500000'
                            : null;
                      },
                    ),
                    const SizedBox(height: AppSizes.md),
                    CustomButton(
                      title: 'Choose or upload thumbnail',
                      icon: Icons.image_outlined,
                      variant: CustomButtonVariant.secondary,
                      onPressed: state.busy ? null : _selectThumbnail,
                    ),
                    const SizedBox(height: AppSizes.sm),
                    if (_selectedThumbnail != null)
                      Text(_selectedThumbnail!.fileName),
                    const SizedBox(height: AppSizes.md),
                    CustomTextField(
                      label: 'Thumbnail URL (optional)',
                      controller: _thumbnail,
                      enabled: !state.busy,
                      keyboardType: TextInputType.url,
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty ||
                            value == widget.initial?.thumbnailUrl ||
                            value == _selectedThumbnail?.path) {
                          return null;
                        }
                        final uri = Uri.tryParse(value!.trim());
                        return uri == null ||
                                uri.scheme != 'https' ||
                                uri.host.isEmpty
                            ? 'Enter a valid HTTPS URL'
                            : null;
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
