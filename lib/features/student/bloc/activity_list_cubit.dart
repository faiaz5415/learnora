import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../model/activity_page.dart';

class ActivityListState<T> {
  const ActivityListState({
    required this.items,
    this.page = 0,
    this.hasNext = false,
    this.busy = false,
    this.error,
    this.notice,
    this.cached = false,
  });
  final List<T> items;
  final int page;
  final bool hasNext, busy, cached;
  final String? error, notice;
}

class ActivityListCubit<T> extends Cubit<ActivityListState<T>> {
  ActivityListCubit(this.fetch, {this.readCache})
    : super(ActivityListState<T>(items: []));
  final Future<ActivityPage<T>> Function(int page) fetch;

  final Future<List<T>?> Function()? readCache;

  Future<void> load({bool more = false}) async {
    if (isClosed || state.busy || (more && !state.hasNext)) return;
    final before = state;
    emit(
      ActivityListState(
        items: before.items,
        page: before.page,
        hasNext: before.hasNext,
        busy: true,
      ),
    );
    try {
      final result = await fetch(more ? before.page + 1 : 1);
      if (!isClosed) {
        emit(
          ActivityListState(
            items: [if (more) ...before.items, ...result.items],
            page: result.page,
            hasNext: result.hasNext,
          ),
        );
      }
    } on ApiException catch (error) {
      if (!more &&
          (error.code == 'NETWORK_ERROR' || error.code == 'TIMEOUT') &&
          readCache != null) {
        try {
          final cached = await readCache!();
          if (cached != null && !isClosed) {
            emit(ActivityListState(items: cached, cached: true));
            return;
          }
        } on Object {
          // A failed cache read must not hide the network error.
        }
      }
      if (!isClosed) {
        emit(
          ActivityListState(
            items: before.items,
            page: before.page,
            hasNext: before.hasNext,
            error: ApiFeedback.message(error),
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          ActivityListState(
            items: before.items,
            page: before.page,
            hasNext: before.hasNext,
            error: 'Unable to load. Please try again.',
          ),
        );
      }
    }
  }

  Future<void> remove(
    Future<void> Function() action,
    bool Function(T) matches,
    String notice,
  ) async {
    if (isClosed || state.busy || state.cached) return;
    final before = state;
    emit(
      ActivityListState(
        items: before.items,
        page: before.page,
        hasNext: before.hasNext,
        busy: true,
      ),
    );
    try {
      await action();
      if (isClosed) return;
      emit(
        ActivityListState(
          items: before.items.where((item) => !matches(item)).toList(),
          page: 0,
          hasNext: false,
          notice: notice,
        ),
      );
      await load();
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          ActivityListState(
            items: before.items,
            page: before.page,
            hasNext: before.hasNext,
            error: ApiFeedback.message(error),
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          ActivityListState(
            items: before.items,
            page: before.page,
            hasNext: before.hasNext,
            error: 'Unable to remove. Please try again.',
          ),
        );
      }
    }
  }
}
