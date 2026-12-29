import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../model/course_page.dart';
import '../model/learning_course.dart';
import '../repository/course_repository.dart';
import '../repository/learning_local_repository.dart';

class CatalogState {
  const CatalogState({
    this.query = '',
    this.category = 'All',
    this.level = 'All levels',
    this.sort = 'Popular',
    this.courses = const [],
    this.categories = const ['All'],
    this.page = 0,
    this.total = 0,
    this.hasNext = false,
    this.isLoading = true,
    this.isLoaded = false,
    this.error,
  });
  final String query, category, level, sort;
  final List<LearningCourse> courses;
  final List<String> categories;
  final int page, total;
  final bool hasNext, isLoading, isLoaded;
  final ApiException? error;

  CatalogState copyWith({
    String? query,
    String? category,
    String? level,
    String? sort,
    List<LearningCourse>? courses,
    List<String>? categories,
    int? page,
    int? total,
    bool? hasNext,
    bool? isLoading,
    bool? isLoaded,
    ApiException? error,
  }) => CatalogState(
    query: query ?? this.query,
    category: category ?? this.category,
    level: level ?? this.level,
    sort: sort ?? this.sort,
    courses: courses ?? this.courses,
    categories: categories ?? this.categories,
    page: page ?? this.page,
    total: total ?? this.total,
    hasNext: hasNext ?? this.hasNext,
    isLoading: isLoading ?? this.isLoading,
    isLoaded: isLoaded ?? this.isLoaded,
    error: error,
  );
}

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(
    this._repository, {
    bool enrolled = false,
    int limit = 20,
    LearningLocalRepository? local,
  }) : _local = local,
       _enrolled = enrolled,
       _limit = limit,
       super(const CatalogState());

  final CourseRepository _repository;
  final LearningLocalRepository? _local;
  final bool _enrolled;
  final int _limit;
  int _generation = 0;
  Timer? _debounce;

  void search(String query) {
    if (query == state.query) return;
    _change(query: query, debounce: true);
  }

  void category(String value) => _change(category: value);
  void level(String value) => _change(level: value);
  void sort(String value) => _change(sort: value);
  void resetFilters() =>
      _change(category: 'All', level: 'All levels', sort: 'Popular');

  void _change({
    String? query,
    String? category,
    String? level,
    String? sort,
    bool debounce = false,
  }) {
    _debounce?.cancel();
    _generation++;
    emit(
      state.copyWith(
        query: query,
        category: category,
        level: level,
        sort: sort,
        courses: const [],
        page: 0,
        total: 0,
        hasNext: false,
        isLoaded: false,
        isLoading: true,
      ),
    );
    if (debounce) {
      _debounce = Timer(const Duration(milliseconds: 350), refresh);
    } else {
      refresh();
    }
  }

  Future<void> refresh() async {
    _debounce?.cancel();
    await _fetch(append: false);
  }

  Future<void> loadMore() async {
    if (!state.hasNext || state.isLoading) return;
    await _fetch(append: true);
  }

  Future<void> _fetch({required bool append}) async {
    if (isClosed) return;
    final generation = ++_generation;
    final before = state;
    emit(before.copyWith(isLoading: true));
    try {
      final page = append ? before.page + 1 : 1;
      final CoursePage result = _enrolled
          ? await _repository.enrolled(
              page: page,
              limit: _limit,
              query: before.query,
            )
          : await _repository.catalog(
              page: page,
              limit: _limit,
              query: before.query,
              category: before.category == 'All' ? '' : before.category,
              level: before.level == 'All levels'
                  ? ''
                  : before.level.toLowerCase(),
              sort: before.sort.toLowerCase(),
            );
      if (isClosed || generation != _generation) return;
      final unique = <String, LearningCourse>{
        if (append)
          for (final course in before.courses) course.id: course,
        for (final course in result.courses) course.id: course,
      };
      final categories = <String>{
        ...before.categories,
        for (final course in result.courses)
          if (course.category.isNotEmpty) course.category,
      };
      emit(
        before.copyWith(
          courses: List.unmodifiable(unique.values),
          categories: List.unmodifiable(categories),
          page: result.page,
          total: result.total,
          hasNext: result.hasNext,
          isLoading: false,
          isLoaded: true,
        ),
      );
    } on ApiException catch (error) {
      if (!append &&
          (error.code == 'NETWORK_ERROR' || error.code == 'TIMEOUT')) {
        try {
          final local = _local;
          final session = local?.sessionId;
          final cached = session == null
              ? null
              : await local!.cachedCourses(session, enrolledOnly: _enrolled);
          if (cached != null &&
              !isClosed &&
              generation == _generation &&
              local?.sessionId == session) {
            final query = before.query.trim().toLowerCase();
            final filtered = cached
                .where(
                  (course) =>
                      '${course.title} ${course.category} ${course.instructor}'
                          .toLowerCase()
                          .contains(query) &&
                      (before.category == 'All' ||
                          course.category == before.category) &&
                      (before.level == 'All levels' ||
                          course.level.toLowerCase() ==
                              before.level.toLowerCase()),
                )
                .toList();
            if (before.sort == 'Title') {
              filtered.sort((a, b) => a.title.compareTo(b.title));
            }
            if (before.sort == 'Rating') {
              filtered.sort((a, b) => b.rating.compareTo(a.rating));
            }
            if (before.sort == 'Popular') {
              filtered.sort((a, b) => b.studentCount.compareTo(a.studentCount));
            }
            emit(
              before.copyWith(
                courses: filtered
                    .take(_limit == 6 ? 6 : filtered.length)
                    .toList(),
                categories: [
                  'All',
                  ...cached
                      .map((course) => course.category)
                      .where((value) => value.isNotEmpty)
                      .toSet(),
                ],
                total: filtered.length,
                page: 1,
                hasNext: false,
                isLoading: false,
                isLoaded: true,
                error: const ApiException(
                  code: 'NETWORK_ERROR',
                  message:
                      'Offline - showing last synced courses. Reconnect for current information.',
                ),
              ),
            );
            return;
          }
        } on Object {
          // Retain the regular error UI if the cached data cannot be decoded.
        }
      }
      if (!isClosed && generation == _generation) {
        emit(before.copyWith(isLoading: false, error: error));
      }
    } on Object {
      if (!isClosed && generation == _generation) {
        emit(
          before.copyWith(
            isLoading: false,
            error: const ApiException(
              code: 'UNKNOWN',
              message: 'Unable to load courses. Please try again.',
            ),
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}

class MyCoursesCubit extends CatalogCubit {
  MyCoursesCubit(super.repository, {super.local}) : super(enrolled: true);
}

class FeaturedCoursesCubit extends CatalogCubit {
  FeaturedCoursesCubit(super.repository, {super.local}) : super(limit: 6);
}
