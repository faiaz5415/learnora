import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/role_detail_page.dart';
import '../bloc/management_cubits.dart';
import '../model/remote_management.dart';
import '../repository/management_repository.dart';

class LiveLearnerRosterScreen extends StatelessWidget {
  const LiveLearnerRosterScreen({
    super.key,
    required this.course,
    required this.role,
  });
  final ManagedCourseData course;
  final AppRole role;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ManagementListCubit<ManagedLearner>(
      (page, query, _) => locator<ManagementRepository>().learners(
        course.id,
        page,
        query: query,
      ),
    )..refresh(),
    child:
        BlocBuilder<
          ManagementListCubit<ManagedLearner>,
          ManagementListState<ManagedLearner>
        >(
          builder: (context, state) {
            final cubit = context.read<ManagementListCubit<ManagedLearner>>();
            return RoleDetailPage(
              role: role,
              title: 'Learners',
              sample: false,
              actions: [
                IconButton(
                  tooltip: 'Refresh learners',
                  onPressed: state.busy ? null : cubit.refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
              children: [
                Text(course.title, style: TextFontStyle.headline),
                CustomTextField(
                  label: 'Search learners',
                  hint: 'Name or email',
                  prefixIcon: const Icon(Icons.search),
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: cubit.search,
                  onChanged: (query) {
                    if (query.isEmpty) {
                      cubit.search('');
                    }
                  },
                ),
                if (state.error != null)
                  StatusBanner(
                    title: state.error!,
                    tone: StatusTone.error,
                    actionLabel: 'Retry',
                    onAction: cubit.refresh,
                  ),
                if (state.busy && state.items.isEmpty)
                  const SkeletonCard(semanticLabel: 'Loading learners'),
                if (!state.busy && state.items.isEmpty && state.error == null)
                  const StateView(
                    title: 'No learners found',
                    message: 'No enrollments match this search.',
                    icon: Icons.people_outline,
                  ),
                for (final learner in state.items)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(learner.name, style: TextFontStyle.cardTitle),
                        Text(learner.email, style: TextFontStyle.caption),
                        const SizedBox(height: AppSizes.sm),
                        Text(
                          'Enrolled ${MaterialLocalizations.of(context).formatMediumDate(learner.enrolledAt.toLocal())}',
                          style: TextFontStyle.caption,
                        ),
                        const SizedBox(height: AppSizes.md),
                        LinearProgressIndicator(
                          value: learner.progress,
                          color: RoleNavigationConfig.accent(role),
                        ),
                        const SizedBox(height: AppSizes.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${learner.percent}% complete',
                                style: TextFontStyle.bodyStrong,
                              ),
                            ),
                            StatusChip(
                              label: learner.percent >= 100
                                  ? 'Completed'
                                  : learner.percent == 0
                                  ? 'Not started'
                                  : 'In progress',
                              tone: learner.percent >= 100
                                  ? StatusTone.success
                                  : StatusTone.info,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                if (state.hasNext)
                  CustomButton(
                    title: 'Load more',
                    variant: CustomButtonVariant.secondary,
                    isLoading: state.busy,
                    onPressed: state.busy ? null : cubit.more,
                  ),
              ],
            );
          },
        ),
  );
}
