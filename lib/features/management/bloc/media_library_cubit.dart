import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../model/teaching_content.dart';
import '../repository/teaching_repository.dart';

String _message(Object error) => error is ApiException
    ? ApiFeedback.message(error)
    : 'Unable to complete this request. Please try again.';

class MediaLibraryState {
  const MediaLibraryState({
    this.items = const [],
    this.page = 0,
    this.hasNext = false,
    this.busy = false,
    this.uploading = false,
    this.needsRefresh = false,
    this.progress,
    this.error,
    this.notice,
  });
  final List<TeachingMedia> items;
  final int page;
  final bool hasNext, busy, uploading, needsRefresh;
  final double? progress;
  final String? error, notice;
}

class MediaLibraryCubit extends Cubit<MediaLibraryState> {
  MediaLibraryCubit(this._repo) : super(const MediaLibraryState());
  final TeachingRepository _repo;
  CancelToken? _cancel;

  Future<void> load({bool more = false}) async {
    if (isClosed ||
        state.busy ||
        (more && (!state.hasNext || state.needsRefresh))) {
      return;
    }
    final before = state;
    emit(
      MediaLibraryState(
        items: before.items,
        page: before.page,
        hasNext: before.hasNext,
        needsRefresh: before.needsRefresh,
        busy: true,
      ),
    );
    try {
      final page = await _repo.media(more ? before.page + 1 : 1);
      if (!isClosed) {
        final merged = {
          for (final item in [
            ...(more ? before.items : <TeachingMedia>[]),
            ...page.items,
          ])
            item.id: item,
        };
        emit(
          MediaLibraryState(
            items: merged.values.toList(),
            page: page.page,
            hasNext: page.hasNext,
          ),
        );
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(
          MediaLibraryState(
            items: before.items,
            page: before.page,
            hasNext: before.hasNext,
            needsRefresh: before.needsRefresh,
            error: _message(error),
          ),
        );
      }
    }
  }

  Future<void> upload(
    TeachingMediaFile file, {
    String? sessionId,
    MediaKind? kind,
  }) async {
    if (isClosed || state.busy || state.needsRefresh) return;
    final before = state;
    final cancel = CancelToken();
    _cancel = cancel;
    emit(
      MediaLibraryState(
        items: before.items,
        page: before.page,
        hasNext: before.hasNext,
        needsRefresh: before.needsRefresh,
        busy: true,
        uploading: true,
        progress: 0,
      ),
    );
    try {
      final result = await _repo.upload(
        file,
        cancel: cancel,
        sessionId: sessionId,
        requiredKind: kind,
        onProgress: (sent, total) {
          if (isClosed ||
              !state.uploading ||
              _cancel != cancel ||
              cancel.isCancelled) {
            return;
          }
          final progress = total <= 0
              ? null
              : (sent / total).clamp(0.0, 1.0).toDouble();
          if (progress != null &&
              state.progress != null &&
              (progress * 100).floor() == (state.progress! * 100).floor()) {
            return;
          }
          emit(
            MediaLibraryState(
              items: before.items,
              page: before.page,
              hasNext: before.hasNext,
              busy: true,
              uploading: true,
              progress: progress,
            ),
          );
        },
      );
      if (!isClosed) {
        emit(
          MediaLibraryState(
            items: [
              result,
              ...before.items.where((item) => item.id != result.id),
            ],
            page: before.page,
            hasNext: before.hasNext,
            notice: 'Upload confirmed. Check processing status below.',
          ),
        );
        await load();
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(
          MediaLibraryState(
            items: before.items,
            page: before.page,
            hasNext: before.hasNext,
            needsRefresh:
                cancel.isCancelled ||
                error is! ApiException ||
                const {
                  'NETWORK_ERROR',
                  'TIMEOUT',
                  'INVALID_RESPONSE',
                  'API_ERROR',
                  'CANCELLED',
                }.contains(error.code) ||
                (error.statusCode ?? 0) >= 500,
            error: cancel.isCancelled
                ? 'Upload cancelled. Refresh the library to check whether the server received it.'
                : _message(error),
          ),
        );
      }
    } finally {
      if (_cancel == cancel) {
        _cancel = null;
      }
    }
  }

  void cancelUpload() => _cancel?.cancel('User cancelled');

  Future<void> mediaChanged(String id) async {
    if (isClosed || state.busy || !state.items.any((item) => item.id == id)) {
      return;
    }
    try {
      final result = await _repo.mediaDetail(id);
      if (!isClosed && !state.busy) {
        emit(
          MediaLibraryState(
            items: state.items
                .map((item) => item.id == id ? result : item)
                .toList(),
            page: state.page,
            hasNext: state.hasNext,
            needsRefresh: state.needsRefresh,
            error: state.error,
          ),
        );
      }
    } on Object {
      // Manual refresh remains available; a socket hint is not a confirmation.
    }
  }

  @override
  Future<void> close() {
    _cancel?.cancel('Media library closed');
    return super.close();
  }
}

class MediaDetailState {
  const MediaDetailState({
    this.media,
    this.busy = false,
    this.verified = false,
    this.deleted = false,
    this.error,
    this.notice,
  });
  final TeachingMedia? media;
  final bool busy, verified, deleted;
  final String? error, notice;
}

class MediaDetailCubit extends Cubit<MediaDetailState> {
  MediaDetailCubit(this._repo, this.id) : super(const MediaDetailState());
  final TeachingRepository _repo;
  final String id;

  Future<void> refresh() => _run(() => _repo.mediaDetail(id));

  Future<void> reprocess() async {
    final media = state.media;
    if (!state.verified ||
        media == null ||
        media.kind != MediaKind.video ||
        media.processing) {
      return;
    }
    await _run(
      () => _repo.reprocess(id),
      notice: 'Processing request confirmed.',
    );
  }

  Future<void> _run(
    Future<TeachingMedia> Function() action, {
    String? notice,
  }) async {
    if (isClosed || state.busy) return;
    final old = state.media;
    emit(MediaDetailState(media: old, busy: true));
    try {
      final media = await action();
      if (!isClosed) {
        emit(MediaDetailState(media: media, verified: true, notice: notice));
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(MediaDetailState(media: old, error: _message(error)));
      }
    }
  }

  Future<void> delete() async {
    if (isClosed || state.busy || !state.verified || state.media == null) {
      return;
    }
    final old = state.media;
    emit(MediaDetailState(media: old, busy: true));
    try {
      await _repo.deleteMedia(id);
      if (!isClosed) {
        emit(const MediaDetailState(deleted: true));
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(MediaDetailState(media: old, error: _message(error)));
      }
    }
  }
}
