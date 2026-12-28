import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/state_view.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../management/model/management_sample.dart';
import '../bloc/lesson_draft_cubit.dart';
import '../data/instructor_ui_samples.dart';
import '../model/instructor_models.dart';
import 'widgets/instructor_page.dart';

class LessonManagerScreen extends StatelessWidget {
  const LessonManagerScreen({super.key, required this.course});
  final ManagementCourse course;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LessonDraftCubit(InstructorUiSamples.lessons(course)),
    child: _LessonManager(course: course),
  );
}

class _LessonManager extends StatelessWidget {
  const _LessonManager({required this.course});
  final ManagementCourse course;
  Future<void> _edit(BuildContext context, TeachingLesson? lesson) async {
    final cubit = context.read<LessonDraftCubit>();
    final result = await Navigator.of(context).push<TeachingLesson>(
      MaterialPageRoute(builder: (_) => _LessonEditor(lesson: lesson)),
    );
    if (!context.mounted || result == null) return;
    cubit.save(
      id: lesson?.id,
      title: result.title,
      type: result.type,
      content: result.content,
      preview: result.preview,
    );
  }

  Future<void> _remove(BuildContext context, TeachingLesson lesson) async {
    final cubit = context.read<LessonDraftCubit>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove draft lesson?'),
        content: const Text(
          'This only changes the local draft list. No server lesson will be deleted.',
        ),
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
    if (context.mounted && confirm == true) cubit.remove(lesson.id);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LessonDraftCubit, List<TeachingLesson>>(
    builder: (context, lessons) => UnsavedDraftGuard(
      isDirty: () => context.read<LessonDraftCubit>().hasChanges,
      child: InstructorPage(
        title: 'Manage lessons',
        bottom: CustomButton(
          title: 'Add lesson',
          icon: Icons.add,
          onPressed: () => _edit(context, null),
        ),
        children: [
          Text(course.title, style: TextFontStyle.headline),
          const StatusBanner(
            title: 'Local curriculum draft',
            message:
                'Add, edit, remove and reorder the example lessons. Changes stay only while this page is open.',
          ),
          if (lessons.isEmpty)
            const StateView(
              title: 'No lessons',
              message: 'Add a lesson to build the curriculum draft.',
              icon: Icons.menu_book_outlined,
            ),
          for (var i = 0; i < lessons.length; i++)
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.secondarySoft,
                        child: Text(
                          '${i + 1}',
                          style: TextFontStyle.bodyStrong.copyWith(
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lessons[i].title,
                              style: TextFontStyle.cardTitle,
                            ),
                            Text(
                              '${lessons[i].type.name.toUpperCase()}${lessons[i].preview ? ' | Preview' : ''}',
                              style: TextFontStyle.caption,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit lesson',
                        onPressed: () => _edit(context, lessons[i]),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Move lesson up',
                        onPressed: i > 0
                            ? () => context.read<LessonDraftCubit>().reorder(
                                i,
                                i - 1,
                              )
                            : null,
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      IconButton(
                        tooltip: 'Move lesson down',
                        onPressed: i < lessons.length - 1
                            ? () => context.read<LessonDraftCubit>().reorder(
                                i,
                                i + 2,
                              )
                            : null,
                        icon: const Icon(Icons.arrow_downward),
                      ),
                      IconButton(
                        tooltip: 'Remove lesson',
                        onPressed: () => _remove(context, lessons[i]),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const CustomButton(
            title: 'Publish lesson changes',
            onPressed: null,
            variant: CustomButtonVariant.secondary,
          ),
        ],
      ),
    ),
  );
}

class _LessonEditor extends StatefulWidget {
  const _LessonEditor({this.lesson});
  final TeachingLesson? lesson;
  @override
  State<_LessonEditor> createState() => _LessonEditorState();
}

class _LessonEditorState extends State<_LessonEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _content;
  late TeachingLessonType _type;
  late bool _preview;
  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.lesson?.title);
    _content = TextEditingController(text: widget.lesson?.content);
    _type = widget.lesson?.type ?? TeachingLessonType.video;
    _preview = widget.lesson?.preview ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UnsavedDraftGuard(
    isDirty: () =>
        _title.text != (widget.lesson?.title ?? '') ||
        _content.text != (widget.lesson?.content ?? '') ||
        _type != (widget.lesson?.type ?? TeachingLessonType.video) ||
        _preview != (widget.lesson?.preview ?? false),
    changes: Listenable.merge([_title, _content]),
    child: InstructorPage(
      title: widget.lesson == null ? 'Add lesson' : 'Edit lesson',
      bottom: CustomButton(
        title: 'Save local draft',
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(
              context,
              TeachingLesson(
                id: widget.lesson?.id ?? '',
                title: _title.text,
                type: _type,
                content: _content.text,
                preview: _preview,
              ),
            );
          }
        },
      ),
      children: [
        const StatusBanner(
          title: 'Lesson draft',
          message:
              'Only the local curriculum is updated. Media upload and permanent saving are not connected.',
        ),
        Form(
          key: _form,
          child: Column(
            children: [
              CustomTextField(
                label: 'Lesson title',
                controller: _title,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Enter a lesson title'
                    : null,
              ),
              const SizedBox(height: AppSizes.lg),
              DropdownButtonFormField<TeachingLessonType>(
                initialValue: _type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Lesson type'),
                items: TeachingLessonType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(type.name.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (type) {
                  if (type != null) setState(() => _type = type);
                },
              ),
              const SizedBox(height: AppSizes.lg),
              CustomTextField(
                label: _type == TeachingLessonType.article
                    ? 'Article content'
                    : 'Lesson description',
                controller: _content,
                maxLines: 5,
              ),
              if (_type != TeachingLessonType.article) ...[
                const SizedBox(height: AppSizes.lg),
                const CustomButton(
                  title: 'Choose media (not connected)',
                  icon: Icons.attach_file,
                  variant: CustomButtonVariant.secondary,
                  onPressed: null,
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Free preview'),
                subtitle: const Text('Allow a preview before enrollment'),
                value: _preview,
                onChanged: (value) => setState(() => _preview = value),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
