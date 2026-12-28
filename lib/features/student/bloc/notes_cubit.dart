import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/student_activity.dart';

class NotesCubit extends Cubit<List<LearningNote>> {
  NotesCubit(List<LearningNote> notes) : super(List.unmodifiable(notes)) {
    _initial = state;
  }
  late final List<LearningNote> _initial;
  bool get hasChanges => !identical(_initial, state);
  int _nextId = 0;
  void add({
    required String course,
    required String lesson,
    required String text,
    String? timestamp,
  }) {
    final body = text.trim();
    if (body.isEmpty) return;
    emit(
      List.unmodifiable([
        LearningNote(
          id: 'local-${_nextId++}',
          course: course,
          lesson: lesson,
          text: body,
          timestamp: timestamp,
        ),
        ...state,
      ]),
    );
  }

  void edit(String id, String text) {
    if (text.trim().isEmpty) return;
    emit(
      List.unmodifiable(
        state.map((note) => note.id == id ? note.withText(text.trim()) : note),
      ),
    );
  }

  void remove(String id) =>
      emit(List.unmodifiable(state.where((note) => note.id != id)));
}
