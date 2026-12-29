import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/skeleton_card.dart';
import '../../../common_widgets/state_view.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../../networks/realtime/realtime_service.dart';
import '../../auth/data/session_store.dart';
import '../../auth/model/auth_session.dart';
import '../../navigation/presentation/widgets/role_detail_page.dart';
import '../bloc/media_library_cubit.dart';
import '../model/teaching_content.dart';
import '../repository/teaching_repository.dart';

class LiveMediaLibraryScreen extends StatelessWidget {
  const LiveMediaLibraryScreen({
    super.key,
    required this.role,
    this.selectKind,
  });
  final AppRole role;
  final MediaKind? selectKind;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MediaLibraryCubit(locator<TeachingRepository>())..load(),
    child: _MediaLibraryBody(role: role, selectKind: selectKind),
  );
}

class _MediaLibraryBody extends StatefulWidget {
  const _MediaLibraryBody({required this.role, this.selectKind});
  final AppRole role;
  final MediaKind? selectKind;
  @override
  State<_MediaLibraryBody> createState() => _MediaLibraryBodyState();
}

class _MediaLibraryBodyState extends State<_MediaLibraryBody> {
  StreamSubscription<RealtimeEvent>? _subscription;
  bool _picking = false;
  @override
  void initState() {
    super.initState();
    if (locator.isRegistered<RealtimeService>()) {
      _subscription = locator<RealtimeService>().events.listen((event) {
        final id = event.data['mediaId'];
        if (mounted && event.type == 'media.processed' && id is String) {
          unawaited(context.read<MediaLibraryCubit>().mediaChanged(id));
        }
      });
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  List<String> _extensions(MediaKind? kind) => switch (kind) {
    MediaKind.video => ['mp4', 'mov', 'webm', 'mkv'],
    MediaKind.audio => ['mp3', 'm4a', 'aac', 'wav', 'ogg'],
    MediaKind.image => ['jpg', 'jpeg', 'png', 'webp', 'gif'],
    MediaKind.pdf => ['pdf'],
    null => [
      'mp4',
      'mov',
      'webm',
      'mkv',
      'mp3',
      'm4a',
      'aac',
      'wav',
      'ogg',
      'jpg',
      'jpeg',
      'png',
      'webp',
      'gif',
      'pdf',
    ],
  };

  Future<void> _pick(BuildContext context) async {
    if (_picking) return;
    final session = locator<SessionStore>().current?.sessionId;
    if (session == null) return;
    final cubit = context.read<MediaLibraryCubit>();
    setState(() => _picking = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _extensions(widget.selectKind),
        allowMultiple: false,
        withData: false,
        withReadStream: false,
      );
      if (!mounted || cubit.isClosed || result == null) return;
      final selection = result.files.single;
      final path = selection.path;
      if (path == null) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          const SnackBar(
            content: Text('The selected file could not be opened.'),
          ),
        );
        return;
      }
      await cubit.upload(
        TeachingMediaFile(
          name: selection.name,
          path: path,
          size: selection.size,
        ),
        sessionId: session,
        kind: widget.selectKind,
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          const SnackBar(
            content: Text('Unable to select a file. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      }
    }
  }

  Future<void> _open(BuildContext context, TeachingMedia item) async {
    final cubit = context.read<MediaLibraryCubit>();
    final selected = await Navigator.of(context).push<TeachingMedia>(
      MaterialPageRoute(
        builder: (_) => _MediaDetailScreen(
          mediaId: item.id,
          role: widget.role,
          selectKind: widget.selectKind,
        ),
      ),
    );
    if (!context.mounted) return;
    if (selected != null) {
      Navigator.of(context).pop(selected);
    } else if (!cubit.isClosed) {
      await cubit.load();
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<MediaLibraryCubit, MediaLibraryState>(
    listenWhen: (_, state) => state.notice != null,
    listener: (context, state) => ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(state.notice!))),
    builder: (context, state) {
      final cubit = context.read<MediaLibraryCubit>();
      final kind = widget.selectKind;
      final visible = state.items
          .where((item) => kind == null || item.kind == kind)
          .toList();
      return PopScope(
        canPop: !state.uploading,
        child: RoleDetailPage(
          role: widget.role,
          sample: false,
          title: kind == null ? 'Media library' : 'Choose ${kind.name}',
          actions: [
            IconButton(
              tooltip: 'Refresh uploads',
              onPressed: state.busy ? null : () => cubit.load(),
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: CustomButton(
            title: state.uploading ? 'Cancel upload' : 'Upload file',
            icon: state.uploading ? Icons.close : Icons.upload_file,
            variant: state.uploading
                ? CustomButtonVariant.secondary
                : CustomButtonVariant.primary,
            onPressed: state.uploading
                ? cubit.cancelUpload
                : state.busy || state.needsRefresh || _picking
                ? null
                : () => _pick(context),
          ),
          children: [
            if (kind != null)
              StatusBanner(
                title: 'Select ${kind.name} media',
                message:
                    'Upload a new file or open a matching file from your library.',
              ),
            if (state.uploading)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.progress == 1
                          ? 'Waiting for server confirmation'
                          : 'Uploading file',
                      style: TextFontStyle.cardTitle,
                    ),
                    const SizedBox(height: AppSizes.md),
                    LinearProgressIndicator(value: state.progress),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      state.progress == null
                          ? 'Transferring...'
                          : '${(state.progress! * 100).floor()}% transferred',
                      style: TextFontStyle.caption,
                    ),
                  ],
                ),
              ),
            if (state.error != null)
              StatusBanner(
                title: state.error!,
                message: state.needsRefresh
                    ? 'Refresh before uploading again to avoid duplicate files.'
                    : null,
                tone: StatusTone.error,
                actionLabel: 'Refresh library',
                onAction: () => cubit.load(),
              ),
            if (state.busy && !state.uploading && state.items.isEmpty)
              const SkeletonCard(semanticLabel: 'Loading uploads'),
            if (!state.busy && visible.isEmpty && state.error == null)
              StateView(
                title: 'No matching uploads',
                message: state.hasNext
                    ? 'Load more files to find matching uploads.'
                    : 'Upload your first file.',
                icon: Icons.video_library_outlined,
              ),
            for (final item in visible)
              AppCard(
                onTap: state.busy || _picking
                    ? null
                    : () => _open(context, item),
                child: _MediaFacts(media: item),
              ),
            if (state.hasNext && !state.needsRefresh)
              CustomButton(
                title: 'Load more',
                variant: CustomButtonVariant.secondary,
                isLoading: state.busy && !state.uploading,
                onPressed: state.busy ? null : () => cubit.load(more: true),
              ),
          ],
        ),
      );
    },
  );
}

class _MediaFacts extends StatelessWidget {
  const _MediaFacts({required this.media});
  final TeachingMedia media;
  @override
  Widget build(BuildContext context) {
    final icon = switch (media.kind) {
      MediaKind.video => Icons.video_file_outlined,
      MediaKind.audio => Icons.audio_file_outlined,
      MediaKind.image => Icons.image_outlined,
      MediaKind.pdf => Icons.picture_as_pdf_outlined,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(media.fileName, style: TextFontStyle.cardTitle),
              Text(
                '${media.kind.name.toUpperCase()} | ${media.sizeLabel}',
                style: TextFontStyle.caption,
              ),
              if (media.kind == MediaKind.video) ...[
                const SizedBox(height: AppSizes.sm),
                StatusChip(
                  label: 'HLS: ${media.hlsStatus}',
                  tone: media.hlsStatus == 'ready'
                      ? StatusTone.success
                      : media.hlsStatus == 'failed'
                      ? StatusTone.error
                      : StatusTone.info,
                ),
              ],
            ],
          ),
        ),
        const Icon(Icons.chevron_right),
      ],
    );
  }
}

class _MediaDetailScreen extends StatelessWidget {
  const _MediaDetailScreen({
    required this.mediaId,
    required this.role,
    this.selectKind,
  });
  final String mediaId;
  final AppRole role;
  final MediaKind? selectKind;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MediaDetailCubit(locator<TeachingRepository>(), mediaId)..refresh(),
    child: _MediaDetailBody(role: role, selectKind: selectKind, id: mediaId),
  );
}

class _MediaDetailBody extends StatefulWidget {
  const _MediaDetailBody({
    required this.role,
    required this.id,
    this.selectKind,
  });
  final AppRole role;
  final String id;
  final MediaKind? selectKind;
  @override
  State<_MediaDetailBody> createState() => _MediaDetailBodyState();
}

class _MediaDetailBodyState extends State<_MediaDetailBody> {
  StreamSubscription<RealtimeEvent>? _subscription;
  Timer? _poll;
  @override
  void initState() {
    super.initState();
    if (locator.isRegistered<RealtimeService>()) {
      _subscription = locator<RealtimeService>().events.listen((event) {
        if (mounted &&
            event.type == 'media.processed' &&
            event.data['mediaId'] == widget.id) {
          unawaited(context.read<MediaDetailCubit>().refresh());
        }
      });
    }
    _poll = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final cubit = context.read<MediaDetailCubit>();
      if (cubit.state.media?.processing == true) {
        unawaited(cubit.refresh());
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _confirm(BuildContext context, {required bool delete}) async {
    final cubit = context.read<MediaDetailCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(delete ? 'Delete media?' : 'Reprocess video?'),
        content: Text(
          delete
              ? 'This removes the uploaded file. Files in use cannot be deleted.'
              : 'Request a new adaptive video version from the server?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      if (delete) {
        await cubit.delete();
      } else {
        await cubit.reprocess();
      }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<MediaDetailCubit, MediaDetailState>(
    listener: (context, state) {
      if (state.deleted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Media deleted.')));
        Navigator.of(context).pop();
      } else if (state.notice != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.notice!)));
      }
    },
    builder: (context, state) {
      final cubit = context.read<MediaDetailCubit>();
      final item = state.media;
      final enabled = state.verified && !state.busy;
      return RoleDetailPage(
        role: widget.role,
        sample: false,
        title: 'Media details',
        actions: [
          IconButton(
            tooltip: 'Refresh media',
            onPressed: state.busy ? null : cubit.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: widget.selectKind == null
            ? null
            : CustomButton(
                title: 'Use this file',
                onPressed: enabled && item?.kind == widget.selectKind
                    ? () => Navigator.of(context).pop(item)
                    : null,
              ),
        children: [
          if (state.error != null)
            StatusBanner(
              title: state.error!,
              tone: StatusTone.error,
              actionLabel: 'Reload media',
              onAction: cubit.refresh,
            ),
          if (state.busy && item == null)
            const SkeletonCard(semanticLabel: 'Loading media'),
          if (item != null) ...[
            AppCard(child: _MediaFacts(media: item)),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('File details', style: TextFontStyle.cardTitle),
                  const SizedBox(height: AppSizes.sm),
                  Text(item.mimeType),
                  Text(
                    'Uploaded ${MaterialLocalizations.of(context).formatMediumDate(item.createdAt.toLocal())}',
                  ),
                ],
              ),
            ),
            if (item.processing)
              const StatusBanner(
                title: 'Video processing',
                message:
                    'The server is preparing adaptive streaming. This screen refreshes processing status.',
              ),
            if (widget.selectKind == null) ...[
              if (item.kind == MediaKind.video)
                CustomButton(
                  title: 'Reprocess HLS',
                  variant: CustomButtonVariant.secondary,
                  isLoading: state.busy,
                  onPressed: enabled && !item.processing
                      ? () => _confirm(context, delete: false)
                      : null,
                ),
              CustomButton(
                title: 'Delete media',
                icon: Icons.delete_outline,
                variant: CustomButtonVariant.secondary,
                onPressed: enabled
                    ? () => _confirm(context, delete: true)
                    : null,
              ),
            ],
          ],
        ],
      );
    },
  );
}
