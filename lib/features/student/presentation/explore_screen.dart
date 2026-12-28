import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/recoverable_content.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/catalog_cubit.dart';
import '../data/student_ui_samples.dart';
import 'course_detail_screen.dart';
import 'widgets/course_card.dart';
import 'widgets/filter_chips.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => CatalogCubit(), child: const _ExploreBody());
}

class _ExploreBody extends StatefulWidget {
  const _ExploreBody();
  @override
  State<_ExploreBody> createState() => _ExploreBodyState();
}

class _ExploreBodyState extends State<_ExploreBody> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openFilters(BuildContext context) {
    final cubit = context.read<CatalogCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<CatalogCubit, CatalogState>(
          builder: (context, state) => Padding(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Filter and sort', style: TextFontStyle.headline),
                  const SizedBox(height: AppSizes.lg),
                  Text('Category', style: TextFontStyle.bodyStrong),
                  FilterChips(
                    items: StudentUiSamples.categories,
                    selected: state.category,
                    onSelected: cubit.category,
                  ),
                  const SizedBox(height: AppSizes.md),
                  Text('Level', style: TextFontStyle.bodyStrong),
                  FilterChips(
                    items: StudentUiSamples.levels,
                    selected: state.level,
                    onSelected: cubit.level,
                  ),
                  const SizedBox(height: AppSizes.md),
                  Text('Sort by', style: TextFontStyle.bodyStrong),
                  FilterChips(
                    items: const ['Popular', 'Rating', 'Title'],
                    selected: state.sort,
                    onSelected: cubit.sort,
                  ),
                  const SizedBox(height: AppSizes.xl),
                  CustomButton(
                    title: 'Apply filters',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  TextButton(
                    onPressed: cubit.resetFilters,
                    child: const Text('Clear filters'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CatalogCubit, CatalogState>(
    builder: (context, state) => WorkspacePage(
      children: [
        const WorkspaceHeader(title: 'Explore courses'),
        const SizedBox(height: AppSizes.md),
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: context.read<CatalogCubit>().search,
                decoration: InputDecoration(
                  hintText: 'Search courses',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: state.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _search.clear();
                            context.read<CatalogCubit>().search('');
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
            const SizedBox(width: AppSizes.sm),
            IconButton.filledTonal(
              onPressed: () => _openFilters(context),
              tooltip: 'Filter courses',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 54),
              icon: const Icon(Icons.tune),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        FilterChips(
          items: StudentUiSamples.levels,
          selected: state.level,
          onSelected: context.read<CatalogCubit>().level,
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          '${state.courses.length} courses \u2022 ${state.sort}',
          style: TextFontStyle.caption,
        ),
        const SizedBox(height: AppSizes.md),
        if (state.courses.isEmpty)
          RecoverableContent(
            phase: ContentPhase.noResults,
            emptyTitle: 'No courses match',
            message: 'Try another search or clear the selected filters.',
            retryLabel: 'Clear search and filters',
            onRetry: () {
              _search.clear();
              context.read<CatalogCubit>()
                ..search('')
                ..resetFilters();
            },
          )
        else
          for (final course in state.courses) ...[
            CourseCard(
              course: course,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(course: course),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.md),
          ],
      ],
    ),
  );
}
