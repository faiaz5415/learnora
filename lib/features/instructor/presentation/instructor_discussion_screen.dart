import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../management/model/management_sample.dart';
import 'widgets/instructor_page.dart';

class InstructorDiscussionScreen extends StatefulWidget {
  const InstructorDiscussionScreen({super.key, required this.course});
  final ManagementCourse course;
  @override
  State<InstructorDiscussionScreen> createState() =>
      _InstructorDiscussionScreenState();
}

class _InstructorDiscussionScreenState
    extends State<InstructorDiscussionScreen> {
  final _draft = TextEditingController();
  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UnsavedDraftGuard(
    isDirty: () => _draft.text.trim().isNotEmpty,
    changes: _draft,
    child: InstructorPage(
      title: 'Course discussion',
      bottom: const CustomButton(
        title: 'Send reply',
        icon: Icons.send_outlined,
        onPressed: null,
      ),
      children: [
        Text(widget.course.title, style: TextFontStyle.headline),
        const StatusBanner(
          title: 'Discussion preview',
          message:
              'The message history is illustrative. Live replies, moderation and reconnect recovery will use the course messaging API and WebSocket.',
        ),
        for (final message in [
          (
            'Arifa Rahman',
            '10:20',
            'Could you explain the practice exercise again?',
          ),
          (
            widget.course.instructor,
            '10:24',
            'Try breaking it into smaller steps. Start from the example in the lesson.',
          ),
          ('Rahim Uddin', '10:31', 'That helped, thank you!'),
        ])
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.secondarySoft,
                  child: Text(
                    message.$1[0],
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
                      Text(message.$1, style: TextFontStyle.bodyStrong),
                      Text(message.$2, style: TextFontStyle.caption),
                      const SizedBox(height: AppSizes.sm),
                      Text(message.$3, style: TextFontStyle.body),
                    ],
                  ),
                ),
              ],
            ),
          ),
        CustomTextField(
          label: 'Reply draft',
          controller: _draft,
          hint: 'Reply to your learners...',
          maxLines: 4,
        ),
      ],
    ),
  );
}
