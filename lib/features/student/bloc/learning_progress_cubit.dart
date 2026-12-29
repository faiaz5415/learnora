import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../model/learning_course.dart';
import '../model/lesson_progress.dart';
import '../repository/course_repository.dart';
import '../repository/learning_local_repository.dart';

class ProgressRow {
  const ProgressRow(this.course, this.details);
  final LearningCourse course;
  final CourseProgress? details;
}

class LearningProgressState {
  const LearningProgressState({
    this.rows = const [],
    this.loading = true,
    this.page = 0,
    this.total = 0,
    this.hasNext = false,
    this.pending = 0,
    this.error,
    this.syncMessage,
  });
  final List<ProgressRow> rows;
  final bool loading, hasNext;
  final int page, total, pending;
  final ApiException? error;
  final String? syncMessage;
}

class LearningProgressCubit extends Cubit<LearningProgressState> {
  LearningProgressCubit(this._repository, this._local)
    : super(const LearningProgressState());
  final CourseRepository _repository;
  final LearningLocalRepository? _local;
  bool _loading = false;

  Future<void> load({bool more = false}) async {
    if (_loading || isClosed || (more && !state.hasNext)) return;
    _loading = true;
    final before = state;
    emit(
      LearningProgressState(
        rows: before.rows,
        page: before.page,
        total: before.total,
        hasNext: before.hasNext,
        pending: before.pending,
      ),
    );
    int pending = before.pending;
    String? message;
    try {
      final local = _local;
      final session = local?.sessionId;
      if (session != null && local != null) {
        try {
          await local.flush(session);
          pending = await local.pendingCount(session);
          message = await local.syncMessage(session);
        } on Object {
          /* online progress can still load */
        }
      }
      final page = await _repository.enrolled(
        page: more ? before.page + 1 : 1,
        limit: 10,
      );
      final rows = <ProgressRow>[];
      ApiException? error;
      // Small batches prevent a burst of progress requests.
      for (var i = 0; i < page.courses.length; i += 3) {
        if (isClosed) return;
        final batch = await Future.wait(
          page.courses.skip(i).take(3).map((course) async {
            try {
              final details = await _repository.progress(course.id);
              return ProgressRow(course.withProgress(details.percent), details);
            } on ApiException catch (failure) {
              error ??= failure;
              return ProgressRow(course, null);
            }
          }),
        );
        rows.addAll(batch);
      }
      if (!isClosed) {
        emit(
          LearningProgressState(
            rows: [if (more) ...before.rows, ...rows],
            loading: false,
            page: page.page,
            total: page.total,
            hasNext: page.hasNext,
            pending: pending,
            syncMessage: message,
            error: error,
          ),
        );
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          LearningProgressState(
            rows: before.rows,
            loading: false,
            page: before.page,
            total: before.total,
            hasNext: before.hasNext,
            pending: pending,
            syncMessage: message,
            error: error,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          LearningProgressState(
            rows: before.rows,
            loading: false,
            page: before.page,
            total: before.total,
            hasNext: before.hasNext,
            pending: pending,
            syncMessage: message,
            error: const ApiException(
              code: 'UNKNOWN',
              message: 'Unable to load progress. Please try again.',
            ),
          ),
        );
      }
    } finally {
      _loading = false;
    }
  }
}
