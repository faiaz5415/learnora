import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/instructor_models.dart';

class LessonDraftCubit extends Cubit<List<TeachingLesson>> {
  LessonDraftCubit(List<TeachingLesson> lessons)
    : super(List.unmodifiable(lessons)) {
    _initial = state;
  }
  late final List<TeachingLesson> _initial;
  bool get hasChanges => !identical(_initial, state);
  int _id = 0;
  void save({
    String? id,
    required String title,
    required TeachingLessonType type,
    required String content,
    required bool preview,
  }) {
    if (title.trim().isEmpty) return;
    final lesson = TeachingLesson(
      id: id ?? 'local-${_id++}',
      title: title.trim(),
      type: type,
      content: content.trim(),
      preview: preview,
    );
    if (id == null) {
      emit(List.unmodifiable([...state, lesson]));
    } else {
      emit(
        List.unmodifiable(state.map((item) => item.id == id ? lesson : item)),
      );
    }
  }

  void remove(String id) =>
      emit(List.unmodifiable(state.where((lesson) => lesson.id != id)));
  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= state.length ||
        newIndex < 0 ||
        newIndex > state.length) {
      return;
    }
    final items = state.toList();
    if (newIndex > oldIndex) newIndex--;
    final lesson = items.removeAt(oldIndex);
    items.insert(newIndex, lesson);
    emit(List.unmodifiable(items));
  }
}
