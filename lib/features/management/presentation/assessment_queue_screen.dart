import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/custom_text_field.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/management_cubits.dart';
import '../model/remote_management.dart';
import '../repository/management_repository.dart';
import 'live_managed_quizzes_screen.dart';

class AssessmentQueueScreen extends StatelessWidget {
  const AssessmentQueueScreen({super.key, required this.actor});
  final AuthUser actor;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ManagementListCubit<ManagedCourseData>(
      (page, query, _) =>
          locator<ManagementRepository>().courses(actor, page, query: query),
    )..refresh(),
    child:
        BlocBuilder<
          ManagementListCubit<ManagedCourseData>,
          ManagementListState<ManagedCourseData>
        >(
          builder: (context, state) {
            final cubit = context
                .read<ManagementListCubit<ManagedCourseData>>();
            return WorkspacePage(
              onRefresh: cubit.refresh,
              children: [
                const WorkspaceHeader(title: 'Assessments'),
                const SizedBox(height: AppSizes.md),
                CustomTextField(
                  label: 'Search courses',
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: cubit.search,
                  onChanged: (query) {
                    if (query.isEmpty && state.query.isNotEmpty) {
                      cubit.search('');
                    }
                  },
                ),
                const SizedBox(height: AppSizes.md),
                const StatusBanner(
                  title: 'Assignment management pending',
                  message:
                      'Select a course to manage its quizzes and review results.',
                ),
                if (state.busy && state.items.isEmpty)
                  const SkeletonCard(semanticLabel: 'Loading courses'),
                if (state.error case final error?)
                  StatusBanner(
                    title: error,
                    tone: StatusTone.error,
                    actionLabel: 'Retry',
                    onAction: cubit.refresh,
                  ),
                if (!state.busy && state.error == null && state.items.isEmpty)
                  const StateView(
                    title: 'No courses found',
                    message: 'Courses you manage appear here.',
                    icon: Icons.quiz_outlined,
                  ),
                for (final course in state.items) ...[
                  AppCard(
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => LiveManagedQuizzesScreen(
                          course: course,
                          role: actor.role,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            course.title,
                            style: TextFontStyle.cardTitle,
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                ],
                if (state.hasNext)
                  CustomButton(
                    title: 'Load more',
                    isLoading: state.busy,
                    onPressed: state.busy ? null : cubit.more,
                  ),
              ],
            );
          },
        ),
  );
}
