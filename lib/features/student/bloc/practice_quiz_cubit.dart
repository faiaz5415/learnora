import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/assessment.dart';

class PracticeQuizState {
  const PracticeQuizState({
    this.index = 0,
    this.answers = const {},
    this.finished = false,
  });
  final int index;
  final Map<int, int> answers;
  final bool finished;
}

class PracticeQuizCubit extends Cubit<PracticeQuizState> {
  PracticeQuizCubit(this.quiz) : super(const PracticeQuizState());
  final PracticeQuiz quiz;
  int get score => state.answers.entries
      .where((entry) => quiz.questions[entry.key].correctIndex == entry.value)
      .length;

  void choose(int option) {
    if (state.finished ||
        option < 0 ||
        option >= quiz.questions[state.index].options.length) {
      return;
    }
    emit(
      PracticeQuizState(
        index: state.index,
        answers: Map.unmodifiable({...state.answers, state.index: option}),
      ),
    );
  }

  void goTo(int index) {
    if (state.finished || index < 0 || index >= quiz.questions.length) return;
    emit(PracticeQuizState(index: index, answers: state.answers));
  }

  void finish() {
    if (state.finished || state.answers.length != quiz.questions.length) return;
    emit(
      PracticeQuizState(
        index: state.index,
        answers: state.answers,
        finished: true,
      ),
    );
  }

  void restart() => emit(const PracticeQuizState());
}
