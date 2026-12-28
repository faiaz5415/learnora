import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/recoverable_content.dart';
import '../../../common_widgets/reliability_banner.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../../navigation/presentation/widgets/workspace_header.dart';
import '../../navigation/presentation/widgets/workspace_page.dart';
import '../bloc/download_filter_cubit.dart';
import '../data/student_ui_samples.dart';
import '../model/learning_course.dart';
import 'widgets/filter_chips.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => DownloadFilterCubit(),
    child: BlocBuilder<DownloadFilterCubit, String>(
      builder: (context, filter) {
        final items = StudentUiSamples.downloads
            .where(
              (item) => switch (filter) {
                'Downloaded' => item.status == DownloadSampleStatus.downloaded,
                'In progress' =>
                  item.status == DownloadSampleStatus.downloading ||
                      item.status == DownloadSampleStatus.paused,
                'Failed' => item.status == DownloadSampleStatus.failed,
                _ => true,
              },
            )
            .toList();
        return WorkspacePage(
          children: [
            const WorkspaceHeader(title: 'Downloads'),
            const SizedBox(height: AppSizes.sm),
            Text(
              'Keep learning when you are offline.',
              style: TextFontStyle.caption,
            ),
            const SizedBox(height: AppSizes.md),
            const SampleDataLabel(),
            const SizedBox(height: AppSizes.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.storage_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSizes.sm),
                      Expanded(
                        child: Text(
                          'Offline storage',
                          style: TextFontStyle.cardTitle,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => const OfflineStorageScreen(),
                          ),
                        ),
                        child: const Text('Manage'),
                      ),
                    ],
                  ),
                  Text('1.24 GB', style: TextFontStyle.headline),
                  const SizedBox(height: AppSizes.sm),
                  const LinearProgressIndicator(value: .62),
                  const SizedBox(height: AppSizes.sm),
                  Text('Example storage usage', style: TextFontStyle.caption),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            FilterChips(
              items: const ['All', 'Downloaded', 'In progress', 'Failed'],
              selected: filter,
              onSelected: context.read<DownloadFilterCubit>().select,
            ),
            const SizedBox(height: AppSizes.md),
            if (items.isEmpty)
              const RecoverableContent(
                phase: ContentPhase.empty,
                emptyTitle: 'No downloads here',
                emptyMessage: 'Downloaded lessons will appear in this list.',
                emptyIcon: Icons.download_outlined,
              )
            else
              for (final item in items) ...[
                DownloadListTile(item: item),
                const SizedBox(height: AppSizes.md),
              ],
            const StatusBanner(
              title: 'Downloads and learning progress are separate',
              message:
                  'Deleting a download should not delete learning progress. File management will be connected later.',
            ),
          ],
        );
      },
    ),
  );
}

class DownloadListTile extends StatelessWidget {
  const DownloadListTile({super.key, required this.item});
  final DownloadSample item;

  @override
  Widget build(BuildContext context) {
    final (label, tone, icon) = switch (item.status) {
      DownloadSampleStatus.downloaded => (
        'Downloaded',
        StatusTone.success,
        Icons.download_done,
      ),
      DownloadSampleStatus.downloading => (
        'Downloading',
        StatusTone.info,
        Icons.downloading,
      ),
      DownloadSampleStatus.paused => (
        'Paused',
        StatusTone.warning,
        Icons.pause_circle_outline,
      ),
      DownloadSampleStatus.failed => (
        'Failed',
        StatusTone.error,
        Icons.error_outline,
      ),
    };
    return AppCard(
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              DownloadDetailsScreen(item: item, label: label, tone: tone),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: tone.background,
            child: Icon(icon, color: tone.foreground),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: TextFontStyle.cardTitle),
                const SizedBox(height: 3),
                Text(item.course, style: TextFontStyle.caption),
                const SizedBox(height: 3),
                Text(item.size, style: TextFontStyle.caption),
                const SizedBox(height: AppSizes.sm),
                StatusChip(label: label, tone: tone),
                if (item.status != DownloadSampleStatus.downloaded) ...[
                  const SizedBox(height: AppSizes.sm),
                  LinearProgressIndicator(
                    value: item.progress,
                    color: tone.foreground,
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class DownloadDetailsScreen extends StatelessWidget {
  const DownloadDetailsScreen({
    super.key,
    required this.item,
    required this.label,
    required this.tone,
  });
  final DownloadSample item;
  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Download details')),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, style: TextFontStyle.headline),
              const SizedBox(height: AppSizes.sm),
              Text(item.course, style: TextFontStyle.body),
              const SizedBox(height: AppSizes.lg),
              StatusChip(label: label, tone: tone),
              const SizedBox(height: AppSizes.md),
              LinearProgressIndicator(
                value: item.progress,
                color: tone.foreground,
              ),
              const SizedBox(height: AppSizes.sm),
              Text(item.size, style: TextFontStyle.caption),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        if (item.status == DownloadSampleStatus.failed)
          const ReliabilityBanner(
            state: ReliabilityState.downloadFailed,
            message:
                'Example failure. Check your connection and free storage before retrying a real download. Retrying is not enabled in this UI.',
          ),
        const StatusBanner(
          title: 'Sample download',
          message:
              'No file has been downloaded by this UI. Actual download actions will be enabled with media integration.',
        ),
      ],
    ),
  );
}

class OfflineStorageScreen extends StatelessWidget {
  const OfflineStorageScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Offline storage')),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Storage used by Learnora',
                style: TextFontStyle.sectionTitle,
              ),
              const SizedBox(height: AppSizes.md),
              Text('1.24 GB', style: TextFontStyle.display),
              const SizedBox(height: AppSizes.md),
              const LinearProgressIndicator(value: .62),
              const SizedBox(height: AppSizes.md),
              Text(
                'Example usage across saved courses',
                style: TextFontStyle.caption,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        for (final entry in const [
          ('Flutter Foundations', '742 MB'),
          ('Networking Fundamentals', '318 MB'),
          ('Data Analytics Essentials', '184 MB'),
        ]) ...[
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(entry.$1, style: TextFontStyle.bodyStrong),
                ),
                Text(entry.$2, style: TextFontStyle.caption),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.sm),
        ],
        const StatusBanner(
          title: 'File management',
          message:
              'Actual device storage usage and download deletion will be available after integration.',
        ),
      ],
    ),
  );
}
