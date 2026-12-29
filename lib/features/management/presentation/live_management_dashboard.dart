import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/section_header.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/bloc/role_navigation_cubit.dart';
import '../../navigation/model/role_destination.dart';
import '../../navigation/presentation/widgets/metric_card.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../../shared_account/presentation/notifications_screen.dart';
import '../bloc/management_cubits.dart';
import '../model/remote_management.dart';
import 'live_managed_course_screen.dart';
import 'live_managed_courses_screen.dart';

class LiveManagementDashboard extends StatelessWidget {
  const LiveManagementDashboard({super.key, required this.user});
  final AuthUser user;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ManagementDashboardCubit, ManagementDashboardState>(
    builder: (context, state) {
      final cubit = context.read<ManagementDashboardCubit>();
      final admin = user.role == AppRole.admin;
      final accent = RoleNavigationConfig.accent(user.role);
      final snapshot = state.snapshot;
      final stats = snapshot?.totals;
      final metrics = stats == null
          ? <(String, String, IconData)>[]
          : [
              (
                '${stats.courses}',
                admin ? 'Courses' : 'My courses',
                Icons.menu_book_outlined,
              ),
              ('${stats.students}', 'Students', Icons.people_outline),
              ('${stats.enrollments}', 'Enrollments', Icons.school_outlined),
              ('BDT ${stats.revenue}', 'Revenue', Icons.payments_outlined),
              (
                '${stats.submissionsToGrade}',
                'Submissions to grade',
                Icons.assignment_outlined,
              ),
              (
                stats.averageRating?.toStringAsFixed(1) ?? 'N/A',
                'Average rating',
                Icons.star_outline,
              ),
            ];
      return WorkspacePage(
        onRefresh: cubit.refresh,
        children: [
          WorkspaceHeader(
            title: user.name,
            user: user,
            subtitle: admin ? 'Platform overview,' : 'Teaching workspace,',
            onNotifications: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => NotificationsScreen(role: user.role),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.sectionGap),
          if (state.error != null) ...[
            StatusBanner(
              title: state.error!,
              message: stats == null
                  ? null
                  : 'Showing the last loaded dashboard.',
              tone: StatusTone.error,
              actionLabel: 'Retry',
              onAction: cubit.refresh,
            ),
            const SizedBox(height: AppSizes.md),
          ],
          if (state.busy && stats == null)
            const SkeletonCard(semanticLabel: 'Loading dashboard'),
          if (stats != null && snapshot != null) ...[
            const SectionHeader(title: 'Overview'),
            const SizedBox(height: AppSizes.md),
            for (var i = 0; i < metrics.length; i += 2) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: MetricCard(
                      value: metrics[i].$1,
                      label: metrics[i].$2,
                      icon: metrics[i].$3,
                      accent: accent,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: MetricCard(
                      value: metrics[i + 1].$1,
                      label: metrics[i + 1].$2,
                      icon: metrics[i + 1].$3,
                      accent: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.md),
            ],
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Course completion', style: TextFontStyle.cardTitle),
                  const SizedBox(height: AppSizes.md),
                  LinearProgressIndicator(
                    value: (stats.completionPercent / 100)
                        .clamp(0.0, 1.0)
                        .toDouble(),
                    color: accent,
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    '${stats.completionPercent}% complete • ${stats.publishedCourses} published courses',
                    style: TextFontStyle.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.sectionGap),
            const SectionHeader(title: 'Enrollment & revenue'),
            const SizedBox(height: AppSizes.md),
            _DashboardTrend(daily: snapshot.daily),
            const SizedBox(height: AppSizes.sectionGap),
            SectionHeader(
              title: 'Top courses',
              actionLabel: 'View all',
              onAction: () => context.read<RoleNavigationCubit>().open(
                admin ? RoleDestination.courses : RoleDestination.myCourses,
              ),
            ),
            const SizedBox(height: AppSizes.md),
            if (snapshot.topCourses.isEmpty)
              const StatusBanner(title: 'No course activity yet'),
            for (final course in snapshot.topCourses) ...[
              AppCard(
                onTap: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) =>
                          LiveManagedCourseScreen(id: course.id, actor: user),
                    ),
                  );
                  if (context.mounted) {
                    await refreshManagement(context);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: TextFontStyle.cardTitle),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      '${course.students} learners • ${course.completionPercent}% complete',
                      style: TextFontStyle.caption,
                    ),
                    Text(
                      'BDT ${course.revenue} • Rating ${course.rating?.toStringAsFixed(1) ?? 'N/A'}',
                      style: TextFontStyle.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.md),
            ],
          ],
        ],
      );
    },
  );
}

class _TrendCubit extends Cubit<bool> {
  _TrendCubit() : super(false);
  void select(bool revenue) => emit(revenue);
}

class _DashboardTrend extends StatelessWidget {
  const _DashboardTrend({required this.daily});
  final List<DashboardDay> daily;
  @override
  Widget build(BuildContext context) {
    if (daily.isEmpty) {
      return const StatusBanner(title: 'No activity for this period');
    }
    return BlocProvider(
      create: (_) => _TrendCubit(),
      child: BlocBuilder<_TrendCubit, bool>(
        builder: (context, revenue) {
          final values = daily
              .map((day) => revenue ? day.revenue : day.enrollments)
              .toList();
          final max = values.fold<num>(
            1,
            (max, value) => value > max ? value : max,
          );
          final total = values.fold<num>(0, (sum, value) => sum + value);
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSizes.sm,
                  children: [
                    ChoiceChip(
                      label: const Text('Enrollments'),
                      selected: !revenue,
                      onSelected: (_) =>
                          context.read<_TrendCubit>().select(false),
                    ),
                    ChoiceChip(
                      label: const Text('Revenue'),
                      selected: revenue,
                      onSelected: (_) =>
                          context.read<_TrendCubit>().select(true),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  revenue ? 'BDT $total' : '$total enrollments',
                  style: TextFontStyle.headline,
                ),
                const Text('Last 7 days'),
                const SizedBox(height: AppSizes.md),
                for (var i = 0; i < daily.length; i++) ...[
                  Text(daily[i].date, style: TextFontStyle.caption),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: (values[i] / max).clamp(0.0, 1.0).toDouble(),
                        ),
                      ),
                      const SizedBox(width: AppSizes.sm),
                      Text('${values[i]}', style: TextFontStyle.bodyStrong),
                    ],
                  ),
                  const SizedBox(height: AppSizes.sm),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
