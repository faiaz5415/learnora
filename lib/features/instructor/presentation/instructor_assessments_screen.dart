import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../common_widgets/state_view.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../data/instructor_ui_samples.dart';
import '../model/instructor_models.dart';
import 'assessment_editor_screen.dart';
import 'submission_review_screen.dart';
import 'widgets/instructor_page.dart';
import 'widgets/instructor_action_tile.dart';

class _AssessmentFilterCubit extends Cubit<String> {
  _AssessmentFilterCubit() : super('All');
  void select(String value) => emit(value);
}

class InstructorAssessmentsScreen extends StatelessWidget {
  const InstructorAssessmentsScreen({super.key, this.course});
  final String? course;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => _AssessmentFilterCubit(),
    child: BlocBuilder<_AssessmentFilterCubit, String>(
      builder: (context, filter) {
        final scoped = InstructorUiSamples.assessments.where(
          (item) => course == null || item.course == course,
        );
        final items = scoped
            .where(
              (item) =>
                  filter == 'All' ||
                  (filter == 'Quizzes' && item.isQuiz) ||
                  (filter == 'Assignments' && !item.isQuiz) ||
                  (filter == 'Needs grading' && item.waiting > 0),
            )
            .toList();
        final waiting = scoped.fold<int>(
          0,
          (total, item) => total + item.waiting,
        );
        final children = <Widget>[
          StatusBanner(
            title: '$waiting submissions to grade',
            message: 'Sample grading queue for ${course ?? 'your courses'}.',
            tone: StatusTone.warning,
          ),
          CustomButton(
            title: 'Create assessment',
            icon: Icons.add,
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => AssessmentEditorScreen(course: course),
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in [
                'All',
                'Quizzes',
                'Assignments',
                'Needs grading',
              ])
                ChoiceChip(
                  label: Text(option),
                  selected: filter == option,
                  selectedColor: AppColors.secondarySoft,
                  showCheckmark: false,
                  onSelected: (_) =>
                      context.read<_AssessmentFilterCubit>().select(option),
                ),
            ],
          ),
          if (items.isEmpty)
            const StateView(
              title: 'No assessments match',
              message: 'Choose another filter or create a draft assessment.',
              icon: Icons.assignment_outlined,
            ),
          for (final item in items)
            AppCard(
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) =>
                      InstructorAssessmentDetailScreen(assessment: item),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.secondarySoft,
                    child: Icon(
                      item.isQuiz
                          ? Icons.quiz_outlined
                          : Icons.assignment_outlined,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: TextFontStyle.cardTitle),
                        Text(item.course, style: TextFontStyle.caption),
                        const SizedBox(height: AppSizes.sm),
                        StatusChip(
                          label: item.isQuiz
                              ? 'Quiz | ${item.durationMinutes} min'
                              : '${item.waiting} waiting',
                          tone: item.waiting > 0
                              ? StatusTone.warning
                              : StatusTone.info,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
        ];
        if (course != null) {
          return InstructorPage(
            title: 'Course assessments',
            children: [
              Text(course!, style: TextFontStyle.headline),
              ...children,
            ],
          );
        }
        return WorkspacePage(
          children: [
            const WorkspaceHeader(title: 'Assessments'),
            const SizedBox(height: AppSizes.md),
            const SampleDataLabel(),
            const SizedBox(height: AppSizes.lg),
            for (final child in children) ...[
              child,
              const SizedBox(height: AppSizes.md),
            ],
          ],
        );
      },
    ),
  );
}

class InstructorAssessmentDetailScreen extends StatelessWidget {
  const InstructorAssessmentDetailScreen({super.key, required this.assessment});
  final TeachingAssessment assessment;
  @override
  Widget build(BuildContext context) => InstructorPage(
    title: 'Assessment details',
    children: [
      Text(assessment.title, style: TextFontStyle.headline),
      Text(assessment.course, style: TextFontStyle.caption),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              assessment.isQuiz ? 'Quiz' : 'Assignment',
              style: TextFontStyle.sectionTitle,
            ),
            const SizedBox(height: AppSizes.sm),
            Text(assessment.description, style: TextFontStyle.body),
            const Divider(height: 24),
            Text(
              '${assessment.maxMarks} marks',
              style: TextFontStyle.bodyStrong,
            ),
            if (assessment.isQuiz)
              Text(
                '${assessment.durationMinutes} minutes',
                style: TextFontStyle.caption,
              ),
          ],
        ),
      ),
      InstructorActionTile(
        title: 'Edit assessment',
        subtitle: 'Update instructions and draft settings',
        icon: Icons.edit_outlined,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => AssessmentEditorScreen(assessment: assessment),
          ),
        ),
      ),
      if (assessment.isQuiz)
        InstructorActionTile(
          title: 'Quiz results',
          subtitle: 'Review example attempts and scores',
          icon: Icons.bar_chart,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => _QuizResultsScreen(assessment: assessment),
            ),
          ),
        )
      else
        InstructorActionTile(
          title: 'Submissions',
          subtitle: '${assessment.waiting} example submissions waiting',
          icon: Icons.assignment_outlined,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => _SubmissionsScreen(assessment: assessment),
            ),
          ),
        ),
      const StatusBanner(
        title: 'Official data not connected',
        message:
            'Assessment edits, official results and grade changes will use the backend.',
      ),
      const CustomButton(
        title: 'Delete assessment',
        icon: Icons.delete_outline,
        variant: CustomButtonVariant.secondary,
        onPressed: null,
      ),
    ],
  );
}

class _SubmissionsScreen extends StatelessWidget {
  const _SubmissionsScreen({required this.assessment});
  final TeachingAssessment assessment;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => _AssessmentFilterCubit(),
    child: BlocBuilder<_AssessmentFilterCubit, String>(
      builder: (context, filter) {
        final items = InstructorUiSamples.submissionsFor(assessment)
            .where(
              (item) =>
                  filter == 'All' ||
                  (filter == 'Awaiting grade' && item.grade == null) ||
                  (filter == 'Graded' && item.grade != null),
            )
            .toList();
        return InstructorPage(
          title: 'Submissions',
          children: [
            Text(assessment.title, style: TextFontStyle.headline),
            const StatusBanner(
              title: 'Sample answers',
              message:
                  'Showing a few illustrative submissions. Review and grading are drafts only.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final label in ['All', 'Awaiting grade', 'Graded'])
                  ChoiceChip(
                    label: Text(label),
                    selected: label == filter,
                    showCheckmark: false,
                    selectedColor: AppColors.secondarySoft,
                    onSelected: (_) =>
                        context.read<_AssessmentFilterCubit>().select(label),
                  ),
              ],
            ),
            if (items.isEmpty)
              const StateView(
                title: 'No matching submissions',
                message: 'Change the status filter.',
                icon: Icons.assignment_outlined,
              ),
            for (final item in items)
              AppCard(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => SubmissionReviewScreen(
                      assessment: assessment,
                      submission: item,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: TextFontStyle.cardTitle,
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    Text(item.date, style: TextFontStyle.caption),
                    const SizedBox(height: AppSizes.sm),
                    Wrap(
                      spacing: AppSizes.sm,
                      runSpacing: AppSizes.sm,
                      children: [
                        StatusChip(
                          label: item.grade == null
                              ? 'Awaiting grade'
                              : '${item.grade}/${assessment.maxMarks} marks',
                          tone: item.grade == null
                              ? StatusTone.warning
                              : StatusTone.success,
                        ),
                        if (item.late)
                          const StatusChip(
                            label: 'Late',
                            tone: StatusTone.warning,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _QuizResultsScreen extends StatelessWidget {
  const _QuizResultsScreen({required this.assessment});
  final TeachingAssessment assessment;
  @override
  Widget build(BuildContext context) => InstructorPage(
    title: 'Quiz results',
    children: [
      Text(assessment.title, style: TextFontStyle.headline),
      const StatusBanner(
        title: 'Sample attempts',
        message:
            'Real scores, attempt states and expiry will come from the quiz results API.',
      ),
      for (final result in [
        ('Arifa Rahman', 8),
        ('Rahim Uddin', 7),
        ('Nabila Ahmed', 10),
      ])
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(result.$1, style: TextFontStyle.cardTitle),
                  ),
                  Text('${result.$2}/10', style: TextFontStyle.bodyStrong),
                ],
              ),
              const SizedBox(height: AppSizes.md),
              LinearProgressIndicator(
                value: result.$2 / 10,
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: AppSizes.sm),
              const StatusChip(
                label: 'Sample submitted',
                tone: StatusTone.success,
              ),
            ],
          ),
        ),
    ],
  );
}
