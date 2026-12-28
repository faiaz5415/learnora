import 'package:flutter_bloc/flutter_bloc.dart';

enum LearningFilter { all, inProgress, completed }

class LearningFilterCubit extends Cubit<LearningFilter> {
  LearningFilterCubit() : super(LearningFilter.all);
  void select(LearningFilter filter) => emit(filter);
}
