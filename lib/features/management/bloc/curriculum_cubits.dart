import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../model/teaching_content.dart';
import '../repository/teaching_repository.dart';

String _message(Object error) => error is ApiException
    ? ApiFeedback.message(error)
    : 'Unable to complete this request. Please try again.';

class CurriculumState {
  const CurriculumState({
    this.lessons = const [],
    this.busy = false,
    this.verified = false,
    this.error,
    this.notice,
  });
  final List<ManagedLesson> lessons;
  final bool busy, verified;
  final String? error, notice;
}

class CurriculumCubit extends Cubit<CurriculumState> {
  CurriculumCubit(this._repo, this.courseId) : super(const CurriculumState());
  final TeachingRepository _repo;
  final String courseId;

  Future<void> refresh() => _run(() => _repo.lessons(courseId));

  Future<void> move(int from, int to) async {
    if (isClosed ||
        state.busy ||
        !state.verified ||
        from < 0 ||
        to < 0 ||
        from >= state.lessons.length ||
        to >= state.lessons.length ||
        from == to) {
      return;
    }
    final ids = state.lessons.map((item) => item.id).toList();
    ids.insert(to, ids.removeAt(from));
    await _run(
      () => _repo.reorder(courseId, ids),
      notice: 'Lesson order saved.',
    );
  }

  Future<void> delete(ManagedLesson lesson) async {
    if (isClosed ||
        state.busy ||
        !state.verified ||
        !state.lessons.any((item) => item.id == lesson.id)) {
      return;
    }
    final previous = state.lessons;
    emit(CurriculumState(lessons: previous, busy: true));
    var remaining = previous;
    try {
      await _repo.deleteLesson(lesson.id);
      remaining = previous.where((item) => item.id != lesson.id).toList();
      if (isClosed) return;
      final fresh = await _repo.lessons(courseId);
      if (!isClosed) {
        emit(
          CurriculumState(
            lessons: fresh,
            verified: true,
            notice: 'Lesson deleted.',
          ),
        );
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(CurriculumState(lessons: remaining, error: _message(error)));
      }
    }
  }

  Future<void> _run(
    Future<List<ManagedLesson>> Function() operation, {
    String? notice,
  }) async {
    if (isClosed || state.busy) return;
    final old = state.lessons;
    emit(CurriculumState(lessons: old, busy: true));
    try {
      final lessons = await operation();
      if (!isClosed) {
        emit(CurriculumState(lessons: lessons, verified: true, notice: notice));
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(CurriculumState(lessons: old, error: _message(error)));
      }
    }
  }
}

class LessonEditorState {
  const LessonEditorState({
    this.lesson,
    this.ready = false,
    this.busy = false,
    this.saved = false,
    this.blocked = false,
    this.error,
  });
  final ManagedLesson? lesson;
  final bool ready, busy, saved, blocked;
  final String? error;
}

class LessonEditorCubit extends Cubit<LessonEditorState> {
  LessonEditorCubit(this._repo, this.courseId, this.lessonId)
    : super(LessonEditorState(ready: lessonId == null));
  final TeachingRepository _repo;
  final String courseId;
  final String? lessonId;

  Future<void> load() async {
    if (isClosed || state.busy || lessonId == null || state.ready) return;
    emit(const LessonEditorState(busy: true));
    try {
      final lesson = await _repo.lesson(courseId, lessonId!);
      if (!isClosed) {
        emit(LessonEditorState(lesson: lesson, ready: true));
      }
    } on Object catch (error) {
      if (!isClosed) {
        emit(LessonEditorState(error: _message(error)));
      }
    }
  }

  Future<void> save(LessonDraft draft) async {
    final lesson = state.lesson;
    if (isClosed ||
        !state.ready ||
        state.busy ||
        state.saved ||
        state.blocked) {
      return;
    }
    emit(LessonEditorState(lesson: lesson, ready: true, busy: true));
    try {
      final result = lesson == null
          ? await _repo.createLesson(courseId, draft)
          : await _repo.updateLesson(lesson, draft);
      if (!isClosed) {
        emit(LessonEditorState(lesson: result, ready: true, saved: true));
      }
    } on Object catch (error) {
      if (!isClosed) {
        final conflict =
            error is ApiException && error.code == 'REVISION_CONFLICT';
        final unknown =
            lesson == null &&
            (error is! ApiException ||
                const {
                  'NETWORK_ERROR',
                  'TIMEOUT',
                  'INVALID_RESPONSE',
                  'API_ERROR',
                }.contains(error.code) ||
                (error.statusCode ?? 0) >= 500);
        emit(
          LessonEditorState(
            lesson: lesson,
            ready: true,
            blocked: conflict || unknown,
            error: _message(error),
          ),
        );
      }
    }
  }
}
