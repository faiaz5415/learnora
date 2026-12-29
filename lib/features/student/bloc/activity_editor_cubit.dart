import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';

class ActivityEditorState {
  const ActivityEditorState({
    this.busy = false,
    this.error,
    this.saved = false,
  });
  final bool busy, saved;
  final String? error;
}

class ActivityEditorCubit extends Cubit<ActivityEditorState> {
  ActivityEditorCubit() : super(const ActivityEditorState());
  Future<void> save(Future<void> Function() action) async {
    if (state.busy || isClosed) return;
    emit(const ActivityEditorState(busy: true));
    try {
      await action();
      if (!isClosed) emit(const ActivityEditorState(saved: true));
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(ActivityEditorState(error: ApiFeedback.message(error)));
      }
    } on Object {
      if (!isClosed) {
        emit(
          const ActivityEditorState(error: 'Unable to save. Please try again.'),
        );
      }
    }
  }
}
