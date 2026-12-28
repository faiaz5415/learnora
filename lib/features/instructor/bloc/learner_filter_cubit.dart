import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/instructor_models.dart';

class LearnerFilterState {
  const LearnerFilterState({this.query = '', this.filter = 'All'});
  final String query, filter;
  List<TeachingLearner> apply(List<TeachingLearner> learners) =>
      learners.where((learner) {
        final text = '${learner.name} ${learner.email}'.toLowerCase();
        return text.contains(query.trim().toLowerCase()) &&
            (filter == 'All' ||
                (filter == 'Completed' && learner.progress == 1) ||
                (filter == 'In progress' &&
                    learner.progress > 0 &&
                    learner.progress < 1) ||
                (filter == 'Not started' && learner.progress == 0));
      }).toList();
}

class LearnerFilterCubit extends Cubit<LearnerFilterState> {
  LearnerFilterCubit() : super(const LearnerFilterState());
  void search(String query) =>
      emit(LearnerFilterState(query: query, filter: state.filter));
  void filter(String filter) =>
      emit(LearnerFilterState(query: state.query, filter: filter));
}
