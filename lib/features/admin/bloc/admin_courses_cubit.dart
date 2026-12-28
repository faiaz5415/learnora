import 'package:flutter_bloc/flutter_bloc.dart';
import '../../management/model/management_sample.dart';

class AdminCoursesState {
  const AdminCoursesState({this.query = '', this.status = 'All'});
  final String query, status;
  List<ManagementCourse> apply(List<ManagementCourse> courses) {
    final term = query.trim().toLowerCase();
    return courses
        .where(
          (course) =>
              '${course.title} ${course.instructor}'.toLowerCase().contains(
                term,
              ) &&
              (status == 'All' || course.status == status),
        )
        .toList();
  }
}

class AdminCoursesCubit extends Cubit<AdminCoursesState> {
  AdminCoursesCubit() : super(const AdminCoursesState());
  void search(String value) =>
      emit(AdminCoursesState(query: value, status: state.status));
  void filter(String value) =>
      emit(AdminCoursesState(query: state.query, status: value));
}
