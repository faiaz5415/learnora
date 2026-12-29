import 'package:flutter/material.dart';
import '../../../common_widgets/unsaved_draft_guard.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../model/learning_course.dart';
import '../../../helpers/di.dart';
import '../../discussion/repository/discussion_repository.dart';
import '../../discussion/presentation/live_discussion_screen.dart';
import 'widgets/student_detail_page.dart';

class DiscussionScreen extends StatefulWidget {
  const DiscussionScreen({super.key, required this.course});
  final LearningCourse course;
  @override
  State<DiscussionScreen> createState() => _DiscussionScreenState();
}

class _DiscussionScreenState extends State<DiscussionScreen> {
  final _message = TextEditingController();
  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.course.isRemote && locator.isRegistered<DiscussionRepository>()
      ? LiveDiscussionScreen(
          courseId: widget.course.id,
          courseTitle: widget.course.title,
        )
      : UnsavedDraftGuard(
          isDirty: () => _message.text.trim().isNotEmpty,
          changes: _message,
          child: StudentDetailPage(
            title: 'Course discussion',
            bottom: const CustomButton(
              title: 'Send message',
              icon: Icons.send_outlined,
              onPressed: null,
            ),
            children: [
              Text(widget.course.title, style: TextFontStyle.headline),
              const StatusBanner(
                title: 'Discussion preview',
                message:
                    'Messages below are examples. Sending and live updates need the course messaging API and WebSocket.',
              ),
              const _DiscussionMessage(
                name: 'Ayesha',
                time: '10:20',
                text:
                    'What is the best way to practise the concepts from this lesson?',
              ),
              _DiscussionMessage(
                name: widget.course.instructor,
                time: '10:24',
                text:
                    'Start with the examples in the lesson and try applying them to a small project.',
                instructor: true,
              ),
              const _DiscussionMessage(
                name: 'Rafi',
                time: '10:31',
                text: 'Thanks! That helps a lot.',
              ),
              const SizedBox(height: AppSizes.md),
              CustomTextField(
                label: 'Message draft',
                controller: _message,
                hint: 'Type your question...',
                maxLines: 3,
              ),
              Text(
                'Draft is only held while this page is open.',
                style: TextFontStyle.caption,
              ),
            ],
          ),
        );
}

class _DiscussionMessage extends StatelessWidget {
  const _DiscussionMessage({
    required this.name,
    required this.time,
    required this.text,
    this.instructor = false,
  });
  final String name, time, text;
  final bool instructor;
  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          backgroundColor: instructor
              ? AppColors.secondarySoft
              : AppColors.primarySoft,
          child: Text(
            name[0],
            style: TextFontStyle.bodyStrong.copyWith(
              color: instructor ? AppColors.secondary : AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$name${instructor ? ' (Instructor)' : ''}',
                style: TextFontStyle.bodyStrong,
              ),
              Text(time, style: TextFontStyle.caption),
              const SizedBox(height: AppSizes.sm),
              Text(text, style: TextFontStyle.body),
            ],
          ),
        ),
      ],
    ),
  );
}
