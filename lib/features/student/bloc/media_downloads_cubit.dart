import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../model/saved_media.dart';
import '../repository/learning_local_repository.dart';
import '../repository/media_download_repository.dart';

class MediaDownloadsState {
  const MediaDownloadsState({
    this.items = const [],
    this.articles = const [],
    this.task,
    this.loading = true,
    this.error,
  });

  final List<SavedMedia> items;
  final List<Map<String, dynamic>> articles;
  final MediaDownloadTask? task;
  final bool loading;
  final String? error;

  int get bytes => items.fold(0, (sum, item) => sum + item.bytes);
}

class MediaDownloadsCubit extends Cubit<MediaDownloadsState> {
  MediaDownloadsCubit(this._repository, {LearningLocalRepository? local})
    : _local = local,
      _session = _repository.sessionId,
      super(const MediaDownloadsState()) {
    _subscription = _repository.changes.listen((_) {
      if (isClosed || !_valid) return;
      final previous = state.task;
      final task = _repository.task;
      emit(
        MediaDownloadsState(
          items: state.items,
          articles: state.articles,
          task: task,
          loading: state.loading,
          error: state.error,
        ),
      );
      if (task?.busy != true &&
          (previous?.busy == true || previous != task || task == null)) {
        load();
      }
    });
  }

  final MediaDownloadRepository _repository;
  final LearningLocalRepository? _local;
  final String? _session;
  StreamSubscription<void>? _subscription;
  int _revision = 0;

  bool get _valid => _session != null && _repository.sessionId == _session;

  Future<void> load() async {
    final revision = ++_revision;
    final session = _session;
    if (isClosed) return;
    if (session == null || !_valid) {
      emit(const MediaDownloadsState(loading: false));
      return;
    }
    try {
      final items = await _repository.list(session);
      final articles = await _local?.savedArticles(session) ?? [];
      if (!isClosed && _valid && revision == _revision) {
        emit(
          MediaDownloadsState(
            items: items,
            articles: articles,
            task: _repository.task,
            loading: false,
          ),
        );
      }
    } on Object {
      if (!isClosed && revision == _revision) {
        emit(
          MediaDownloadsState(
            items: state.items,
            articles: state.articles,
            task: _repository.task,
            loading: false,
            error: 'Unable to read downloads. Please retry.',
          ),
        );
      }
    }
  }

  Future<void> download(
    String lessonId,
    String courseTitle,
    String title,
  ) async {
    final session = _session;
    if (session == null || !_valid || isClosed) return;
    await _repository.download(session, lessonId, courseTitle, title);
    if (!isClosed) await load();
  }

  void cancel() {
    final session = _session;
    if (session != null && _valid) _repository.cancel(session);
  }

  Future<void> remove(String lessonId, {bool article = false}) async {
    final session = _session;
    if (session == null || !_valid || isClosed) return;
    try {
      if (article) {
        await _local?.removeArticle(session, lessonId);
      } else {
        await _repository.remove(session, lessonId);
      }
      await load();
    } on Object {
      if (!isClosed) {
        emit(
          MediaDownloadsState(
            items: state.items,
            articles: state.articles,
            task: state.task,
            loading: false,
            error: 'Unable to remove this download. Please retry.',
          ),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
