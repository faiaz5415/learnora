import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../student/model/activity_page.dart';
import '../../auth/model/auth_session.dart';
import '../model/remote_management.dart';
import '../repository/management_repository.dart';

String _message(Object error) => error is ApiException
    ? ApiFeedback.message(error)
    : 'Unable to complete this request. Please try again.';

class ManagementDashboardState {
  const ManagementDashboardState({
    this.snapshot,
    this.busy = false,
    this.error,
  });
  final ManagementSnapshot? snapshot;
  final bool busy;
  final String? error;
}

class ManagementDashboardCubit extends Cubit<ManagementDashboardState> {
  ManagementDashboardCubit(this._repo)
    : super(const ManagementDashboardState());
  final ManagementRepository _repo;
  Future<void> refresh() async {
    if (isClosed || state.busy) return;
    final old = state.snapshot;
    emit(ManagementDashboardState(snapshot: old, busy: true));
    try {
      final result = await _repo.dashboard();
      if (!isClosed) {
        emit(ManagementDashboardState(snapshot: result));
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(ManagementDashboardState(snapshot: old, error: _message(error)));
      }
    }
  }
}

class ManagementListState<T> {
  const ManagementListState({
    required this.items,
    this.page = 0,
    this.hasNext = false,
    this.query = '',
    this.filter = '',
    this.busy = false,
    this.error,
  });
  final List<T> items;
  final int page;
  final bool hasNext, busy;
  final String query, filter;
  final String? error;
}

/// Discard stale network responses if the user changes search or filters.
class ManagementListCubit<T> extends Cubit<ManagementListState<T>> {
  ManagementListCubit(this.fetch) : super(ManagementListState<T>(items: []));
  final Future<ActivityPage<T>> Function(int page, String query, String filter)
  fetch;
  int _generation = 0;

  Future<void> search(String query) =>
      _load(query: query.trim(), filter: state.filter, reset: true);
  Future<void> filter(String filter) =>
      _load(query: state.query, filter: filter, reset: true);
  Future<void> refresh() =>
      _load(query: state.query, filter: state.filter, reset: false);
  Future<void> more() =>
      _load(query: state.query, filter: state.filter, reset: false, more: true);

  Future<void> _load({
    required String query,
    required String filter,
    required bool reset,
    bool more = false,
  }) async {
    if (isClosed || (more && (state.busy || !state.hasNext))) return;
    final generation = ++_generation;
    final previous = state;
    final items = reset ? <T>[] : previous.items;
    emit(
      ManagementListState(
        items: items,
        query: query,
        filter: filter,
        page: reset ? 0 : previous.page,
        hasNext: !reset && previous.hasNext,
        busy: true,
      ),
    );
    try {
      final result = await fetch(more ? previous.page + 1 : 1, query, filter);
      if (!isClosed && generation == _generation) {
        emit(
          ManagementListState(
            items: [if (more) ...previous.items, ...result.items],
            query: query,
            filter: filter,
            page: result.page,
            hasNext: result.hasNext,
          ),
        );
      }
    } on Object catch (error) {
      if (!isClosed && generation == _generation) {
        emit(
          ManagementListState(
            items: items,
            query: query,
            filter: filter,
            page: reset ? 0 : previous.page,
            hasNext: !reset && previous.hasNext,
            error: _message(error),
          ),
        );
      }
    }
  }
}

class ManagedCourseState {
  const ManagedCourseState({
    this.course,
    this.busy = false,
    this.error,
    this.verified = false,
    this.deleted = false,
  });
  final ManagedCourseData? course;
  final bool busy, verified, deleted;
  final String? error;
}

class ManagedCourseCubit extends Cubit<ManagedCourseState> {
  ManagedCourseCubit(this._repo, this.id, this.actor)
    : super(const ManagedCourseState());
  final ManagementRepository _repo;
  final String id;
  final AuthUser actor;

  bool _owned(ManagedCourseData course) =>
      actor.role == AppRole.admin ||
      actor.role == AppRole.instructor && course.instructorId == actor.id;

  Future<void> refresh() => _run(() => _repo.detail(id));
  Future<void> changeStatus(String status) async {
    final course = state.course;
    if (!state.verified ||
        course == null ||
        !_owned(course) ||
        !course.allowedStatuses.contains(status)) {
      return;
    }
    await _run(() => _repo.changeStatus(id, status));
  }

  Future<void> _run(Future<ManagedCourseData> Function() operation) async {
    if (isClosed || state.busy) return;
    final old = state.course;
    emit(ManagedCourseState(course: old, busy: true));
    try {
      final course = await operation();
      if (isClosed) return;
      if (!_owned(course)) {
        emit(
          const ManagedCourseState(
            error: 'You do not have permission to manage this course.',
          ),
        );
        return;
      }
      emit(ManagedCourseState(course: course, verified: true));
    } on Object catch (error) {
      if (!isClosed) {
        emit(ManagedCourseState(course: old, error: _message(error)));
      }
    }
  }

  Future<void> delete() async {
    final course = state.course;
    if (isClosed ||
        state.busy ||
        !state.verified ||
        course == null ||
        !_owned(course) ||
        course.studentCount > 0) {
      return;
    }
    emit(ManagedCourseState(course: course, busy: true));
    try {
      await _repo.delete(id);
      if (!isClosed) {
        emit(const ManagedCourseState(deleted: true));
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(ManagedCourseState(course: course, error: _message(error)));
      }
    }
  }
}

class CourseEditorState {
  const CourseEditorState({
    this.busy = false,
    this.saved,
    this.error,
    this.conflict = false,
    this.outcomeUnknown = false,
  });
  final bool busy, conflict, outcomeUnknown;
  final ManagedCourseData? saved;
  final String? error;
}

class CourseEditorCubit extends Cubit<CourseEditorState> {
  CourseEditorCubit(this._repo, this.initial)
    : super(const CourseEditorState());
  final ManagementRepository _repo;
  final ManagedCourseData? initial;
  Future<void> save(CourseDraft draft) async {
    if (isClosed ||
        state.busy ||
        state.saved != null ||
        state.conflict ||
        state.outcomeUnknown) {
      return;
    }
    emit(const CourseEditorState(busy: true));
    try {
      final result = initial == null
          ? await _repo.create(draft)
          : await _repo.update(initial!, draft);
      if (!isClosed) {
        emit(CourseEditorState(saved: result));
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(
          CourseEditorState(
            error: _message(error),
            conflict:
                error is ApiException && error.code == 'REVISION_CONFLICT',
            outcomeUnknown:
                initial == null &&
                (error is! ApiException ||
                    const {
                      'NETWORK_ERROR',
                      'TIMEOUT',
                      'INVALID_RESPONSE',
                      'API_ERROR',
                    }.contains(error.code) ||
                    (error.statusCode ?? 0) >= 500),
          ),
        );
      }
    }
  }
}
