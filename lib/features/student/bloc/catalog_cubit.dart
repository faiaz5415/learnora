import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/student_ui_samples.dart';
import '../model/learning_course.dart';

class CatalogState {
  const CatalogState({
    this.query = '',
    this.category = 'All',
    this.level = 'All levels',
    this.sort = 'Popular',
  });
  final String query, category, level, sort;

  List<LearningCourse> get courses {
    final term = query.trim().toLowerCase();
    final result = StudentUiSamples.courses
        .where(
          (course) =>
              (term.isEmpty ||
                  '${course.title} ${course.category} ${course.instructor}'
                      .toLowerCase()
                      .contains(term)) &&
              (category == 'All' || category == course.category) &&
              (level == 'All levels' || level == course.level),
        )
        .toList();
    switch (sort) {
      case 'Rating':
        result.sort((a, b) => b.rating.compareTo(a.rating));
      case 'Title':
        result.sort((a, b) => a.title.compareTo(b.title));
      default:
        result.sort((a, b) => b.studentCount.compareTo(a.studentCount));
    }
    return result;
  }
}

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit() : super(const CatalogState());
  void search(String query) => emit(
    CatalogState(
      query: query,
      category: state.category,
      level: state.level,
      sort: state.sort,
    ),
  );
  void category(String category) => emit(
    CatalogState(
      query: state.query,
      category: category,
      level: state.level,
      sort: state.sort,
    ),
  );
  void level(String level) => emit(
    CatalogState(
      query: state.query,
      category: state.category,
      level: level,
      sort: state.sort,
    ),
  );
  void sort(String sort) => emit(
    CatalogState(
      query: state.query,
      category: state.category,
      level: state.level,
      sort: sort,
    ),
  );
  void resetFilters() => emit(CatalogState(query: state.query));
}
