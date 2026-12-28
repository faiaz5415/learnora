import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import 'package:flutter/services.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/text_font_style.dart';
import '../../management/model/management_sample.dart';
import '../../auth/model/auth_session.dart';
import 'widgets/instructor_page.dart';

class CourseEditorScreen extends StatefulWidget {
  const CourseEditorScreen({
    super.key,
    this.course,
    this.role = AppRole.instructor,
  });
  final ManagementCourse? course;
  final AppRole role;
  @override
  State<CourseEditorScreen> createState() => _CourseEditorScreenState();
}

class _CourseEditorScreenState extends State<CourseEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  final _description = TextEditingController();
  final _price = TextEditingController();
  late String _category;
  String _level = 'Beginner';
  static const _categories = {
    'flutter': 'Programming',
    'data': 'Data',
    'network': 'Networking',
    'design': 'Design',
    'business': 'Business',
  };

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.course?.title);
    _category = _categories[widget.course?.subject] ?? 'Programming';
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'This field is required' : null;

  void _review() {
    if (!_form.currentState!.validate()) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review course draft'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_title.text.trim(), style: TextFontStyle.cardTitle),
              Text('$_category | $_level'),
              Text('BDT ${_price.text.trim()}'),
              Text(_description.text.trim()),
              const SizedBox(height: 12),
              const Text(
                'This is a draft preview. No course will be created, updated or published.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to editor'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => UnsavedDraftGuard(
    isDirty: () =>
        _title.text != (widget.course?.title ?? '') ||
        _description.text.isNotEmpty ||
        _price.text.isNotEmpty ||
        _category != (_categories[widget.course?.subject] ?? 'Programming') ||
        _level != 'Beginner',
    changes: Listenable.merge([_title, _description, _price]),
    child: InstructorPage(
      role: widget.role,
      title: widget.course == null ? 'Create course' : 'Edit course',
      bottom: CustomButton(title: 'Review draft', onPressed: _review),
      children: [
        const StatusBanner(
          title: 'Course draft only',
          message:
              'Create and edit fields here to review the UI. Publishing and saving will require the course API.',
        ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                label: 'Course title',
                controller: _title,
                hint: 'e.g. Flutter Foundations',
                validator: _required,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Description',
                controller: _description,
                hint: 'What will students learn?',
                maxLines: 5,
                validator: _required,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories.values
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _level,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Level'),
                items: ['Beginner', 'Intermediate', 'Advanced']
                    .map(
                      (level) =>
                          DropdownMenuItem(value: level, child: Text(level)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _level = value);
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Price (BDT)',
                controller: _price,
                hint: '0 for a free course',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) => int.tryParse(value ?? '') == null
                    ? 'Enter a valid price'
                    : null,
              ),
              const SizedBox(height: 16),
              const CustomButton(
                title: 'Upload course thumbnail',
                icon: Icons.image_outlined,
                variant: CustomButtonVariant.secondary,
                onPressed: null,
              ),
            ],
          ),
        ),
        const StatusBanner(
          title: 'Content visibility',
          message:
              'New courses begin as drafts. Status changes require backend confirmation.',
        ),
      ],
    ),
  );
}
