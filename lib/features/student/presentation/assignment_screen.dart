import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../model/assessment.dart';
import 'widgets/student_detail_page.dart';

class AssignmentScreen extends StatefulWidget {
  const AssignmentScreen({super.key, required this.assignment});
  final AssignmentSample assignment;
  @override
  State<AssignmentScreen> createState() => _AssignmentScreenState();
}

class _AssignmentScreenState extends State<AssignmentScreen> {
  final _answer = TextEditingController();
  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assignment = widget.assignment;
    return UnsavedDraftGuard(
      isDirty: () => _answer.text.trim().isNotEmpty,
      changes: _answer,
      child: StudentDetailPage(
        title: 'Assignment',
        bottom: assignment.grade == null
            ? const CustomButton(title: 'Submit assignment', onPressed: null)
            : null,
        children: [
          Text(assignment.title, style: TextFontStyle.headline),
          Text(
            '${assignment.course} | ${assignment.maxMarks} marks',
            style: TextFontStyle.caption,
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Instructions', style: TextFontStyle.sectionTitle),
                const SizedBox(height: AppSizes.md),
                Text(assignment.instructions, style: TextFontStyle.body),
              ],
            ),
          ),
          if (assignment.grade != null) ...[
            StatusBanner(
              title: 'Sample grade: ${assignment.grade}/${assignment.maxMarks}',
              tone: StatusTone.success,
              message: assignment.feedback,
            ),
          ] else ...[
            const StatusBanner(
              title: 'Submission not connected',
              message:
                  'You can try writing your answer. The draft stays only while this page is open. File upload and official submission require the backend.',
            ),
            CustomTextField(
              label: 'Your answer',
              hint: 'Explain your approach or paste a link...',
              controller: _answer,
              maxLines: 7,
              keyboardType: TextInputType.multiline,
            ),
            const CustomButton(
              title: 'Attach file (not connected)',
              icon: Icons.attach_file,
              variant: CustomButtonVariant.secondary,
              onPressed: null,
            ),
          ],
        ],
      ),
    );
  }
}
