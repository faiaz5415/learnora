import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../model/course_page.dart';
import '../model/learning_course.dart';
import '../model/lesson_progress.dart';
import '../repository/course_repository.dart';
import '../repository/student_activity_repository.dart';

class CourseDetailState {
  const CourseDetailState({
    required this.course,
    this.lessons,
    this.progress,
    this.busy = true,
    this.verified = false,
    this.error,
    this.notice,
  });
  final LearningCourse course;
  final List<CourseLesson>? lessons;
  final CourseProgress? progress;
  final bool busy, verified;
  final ApiException? error;
  final String? notice;
}

class CourseDetailCubit extends Cubit<CourseDetailState> {
  CourseDetailCubit(this._repository, LearningCourse initial, {this.activity})
    : super(CourseDetailState(course: initial));
  final CourseRepository _repository;
  final StudentActivityRepository? activity;
  bool _inFlight = false;

  Future<void> load() async {
    if (_inFlight || isClosed) return;
    _inFlight = true;
    await _reload();
    _inFlight = false;
  }

  Future<void> _reload() async {
    var course = state.course;
    var verified = false;
    List<CourseLesson>? lessons;
    emit(CourseDetailState(course: course));
    try {
      final fresh = await _repository.detail(course.id);
      if (isClosed) return;
      // The detail contract does not contain a completion percent.
      course = fresh.enrolled && course.hasProgress
          ? fresh.withProgress(course.percentage)
          : fresh;
      verified = true;
      lessons = await _repository.lessons(course.id);
      final progress = course.enrolled
          ? await _repository.progress(course.id)
          : null;
      if (progress != null) course = course.withProgress(progress.percent);
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: course,
            lessons: lessons,
            progress: progress,
            busy: false,
            verified: true,
          ),
        );
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: course,
            busy: false,
            verified: verified,
            lessons: lessons,
            error: error,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: course,
            busy: false,
            verified: verified,
            lessons: lessons,
            error: const ApiException(
              code: 'UNKNOWN',
              message: 'Unable to load course. Please try again.',
            ),
          ),
        );
      }
    }
  }

  Future<void> toggleBookmark() async {
    final before = state;
    final saved = before.course.isBookmarked;
    final repo = activity;
    if (_inFlight ||
        isClosed ||
        !before.verified ||
        saved == null ||
        repo == null) {
      return;
    }
    _inFlight = true;
    emit(
      CourseDetailState(
        course: before.course,
        lessons: before.lessons,
        progress: before.progress,
        verified: true,
      ),
    );
    try {
      await repo.bookmark(before.course.id, !saved);
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: before.course.withBookmark(!saved),
            lessons: before.lessons,
            progress: before.progress,
            verified: true,
            busy: false,
            notice: saved ? 'Removed from wishlist.' : 'Saved to wishlist.',
          ),
        );
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: before.course,
            lessons: before.lessons,
            progress: before.progress,
            verified: true,
            busy: false,
            error: error,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: before.course,
            lessons: before.lessons,
            progress: before.progress,
            verified: true,
            busy: false,
            error: const ApiException(
              code: 'UNKNOWN',
              message: 'Unable to update wishlist. Please try again.',
            ),
          ),
        );
      }
    } finally {
      _inFlight = false;
    }
  }

  Future<void> changeEnrollment({required bool enroll}) async {
    if (_inFlight ||
        isClosed ||
        !state.verified ||
        state.course.enrolled == enroll) {
      return;
    }
    if (enroll &&
        (state.course.price != 0 || state.course.status != 'published')) {
      return;
    }
    _inFlight = true;
    final before = state;
    emit(
      CourseDetailState(
        course: before.course,
        lessons: before.lessons,
        verified: true,
      ),
    );
    try {
      if (enroll) {
        await _repository.enroll(before.course.id);
      } else {
        await _repository.leave(before.course.id);
      }
      if (isClosed) return;
      emit(
        CourseDetailState(
          course: before.course.withEnrollment(enroll),
          verified: true,
          notice: enroll
              ? 'Enrolled successfully.'
              : 'You have left the course.',
        ),
      );
      await _reload();
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: before.course,
            lessons: before.lessons,
            progress: before.progress,
            verified: true,
            busy: false,
            error: error,
          ),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(
          CourseDetailState(
            course: before.course,
            lessons: before.lessons,
            progress: before.progress,
            verified: true,
            busy: false,
            error: const ApiException(
              code: 'UNKNOWN',
              message: 'Unable to complete the request. Please try again.',
            ),
          ),
        );
      }
    } finally {
      _inFlight = false;
    }
  }
}
