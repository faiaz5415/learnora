import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../management/model/management_sample.dart';
import '../../management/presentation/widgets/management_filters.dart';
import '../bloc/learner_filter_cubit.dart';
import '../data/instructor_ui_samples.dart';
import 'widgets/instructor_page.dart';

class LearnerRosterScreen extends StatelessWidget {
  const LearnerRosterScreen({super.key, required this.course});
  final ManagementCourse course;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LearnerFilterCubit(),
    child: BlocBuilder<LearnerFilterCubit, LearnerFilterState>(
      builder: (context, state) {
        final cubit = context.read<LearnerFilterCubit>();
        final learners = state.apply(InstructorUiSamples.learners(course));
        return InstructorPage(
          title: 'Learners',
          children: [
            Text(course.title, style: TextFontStyle.headline),
            Text(
              '${course.learners} sample enrollments | Showing example learners',
              style: TextFontStyle.caption,
            ),
            CustomTextField(
              label: 'Search learners',
              hint: 'Name or email',
              prefixIcon: const Icon(Icons.search),
              onChanged: cubit.search,
            ),
            ManagementFilters(
              labels: const ['All', 'In progress', 'Completed', 'Not started'],
              selected: state.filter,
              onSelected: cubit.filter,
            ),
            if (learners.isEmpty)
              const StateView(
                title: 'No matching learners',
                message: 'There are no sample learners matching your filters.',
                icon: Icons.people_outline,
              ),
            for (final learner in learners)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.secondarySoft,
                          child: Text(
                            learner.name[0],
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
                                learner.name,
                                style: TextFontStyle.cardTitle,
                              ),
                              Text(learner.email, style: TextFontStyle.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.md),
                    LinearProgressIndicator(
                      value: learner.progress,
                      color: AppColors.secondary,
                      backgroundColor: AppColors.secondarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${learner.completed}/${learner.total} lessons',
                            style: TextFontStyle.caption,
                          ),
                        ),
                        Text(
                          '${(learner.progress * 100).round()}%',
                          style: TextFontStyle.bodyStrong,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.sm),
                    StatusChip(
                      label: learner.progress == 1
                          ? 'Completed'
                          : learner.progress == 0
                          ? 'Not started'
                          : 'In progress',
                      tone: learner.progress == 1
                          ? StatusTone.success
                          : StatusTone.info,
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
