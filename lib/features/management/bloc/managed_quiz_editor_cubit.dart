import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../model/managed_quiz.dart';
import '../model/remote_management.dart';
import '../repository/managed_quiz_repository.dart';

class ManagedQuizEditorState {
  const ManagedQuizEditorState({
    this.questions,
    this.busy = false,
    this.saved = false,
    this.blocked = false,
    this.error,
  });
  final List<ManagedQuizQuestion>? questions;
  final bool busy, saved, blocked;
  final String? error;
}

class ManagedQuizEditorCubit extends Cubit<ManagedQuizEditorState> {
  ManagedQuizEditorCubit(this._repository, this.course, this.quiz)
    : super(ManagedQuizEditorState(questions: quiz == null ? const [] : null));

  final ManagedQuizRepository _repository;
  final ManagedCourseData course;
  final ManagedQuiz? quiz;

  Future<void> load() async {
    final existing = quiz;
    if (existing == null || isClosed || state.busy) return;
    emit(const ManagedQuizEditorState(busy: true));
    try {
      final questions = await _repository.questions(course, existing.id);
      if (!isClosed) emit(ManagedQuizEditorState(questions: questions));
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(ManagedQuizEditorState(error: ApiFeedback.message(error)));
      }
    }
  }

  Future<void> save(ManagedQuizDraft draft) async {
    final questions = state.questions;
    if (isClosed ||
        state.busy ||
        state.blocked ||
        state.saved ||
        questions == null) {
      return;
    }
    emit(ManagedQuizEditorState(questions: questions, busy: true));
    try {
      final existing = quiz;
      if (existing == null) {
        await _repository.create(course, draft);
      } else {
        await _repository.update(course, existing.id, draft);
      }
      if (!isClosed) {
        emit(ManagedQuizEditorState(questions: questions, saved: true));
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        final blocked =
            const {
              'NETWORK_ERROR',
              'TIMEOUT',
              'INVALID_RESPONSE',
              'API_ERROR',
            }.contains(error.code) ||
            (error.statusCode ?? 0) >= 500 ||
            error.statusCode == 404 ||
            error.statusCode == 409;
        emit(
          ManagedQuizEditorState(
            questions: questions,
            blocked: blocked,
            error: ApiFeedback.message(error),
          ),
        );
      }
    }
  }
}
