import 'package:flutter/material.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/state_view.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../repository/assessment_repository.dart';
import 'live_assessments_screen.dart';
import '../data/assessment_samples.dart';
import '../model/learning_course.dart';
import 'assignment_screen.dart';
import 'practice_quiz_screen.dart';
import 'widgets/student_action_tile.dart';
import 'widgets/student_detail_page.dart';

class AssessmentsScreen extends StatelessWidget {
  const AssessmentsScreen({super.key, this.course});
  final LearningCourse? course;
  @override
  Widget build(BuildContext context) {
    if (locator.isRegistered<AssessmentRepository>()) {
      return LiveAssessmentsScreen(course: course);
    }
    final available = course == null || course!.id == 'sample-flutter';
    return StudentDetailPage(
      title: 'Assessments',
      children: [
        if (course != null) Text(course!.title, style: TextFontStyle.headline),
        const StatusBanner(
          title: 'Assessments require internet',
          message:
              'Official attempts and submissions must be confirmed by the server. Try the local practice experience below.',
        ),
        if (!available)
          const StateView(
            title: 'No sample assessments',
            message:
                'Course assessments will appear when connected to the backend.',
            icon: Icons.quiz_outlined,
          )
        else ...[
          Text('Quizzes', style: TextFontStyle.sectionTitle),
          StudentActionTile(
            title: AssessmentSamples.quiz.title,
            subtitle: '4 questions | Practice only',
            icon: Icons.quiz_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    const PracticeQuizScreen(quiz: AssessmentSamples.quiz),
              ),
            ),
          ),
          Text('Assignments', style: TextFontStyle.sectionTitle),
          for (final assignment in AssessmentSamples.assignments)
            StudentActionTile(
              title: assignment.title,
              subtitle: assignment.grade == null
                  ? 'Not submitted | ${assignment.maxMarks} marks'
                  : 'Sample grade: ${assignment.grade}/${assignment.maxMarks}',
              icon: Icons.assignment_outlined,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => AssignmentScreen(assignment: assignment),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
