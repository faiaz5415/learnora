import '../../../networks/api_access.dart';
import '../../../networks/endpoints.dart';
import '../../auth/model/auth_session.dart';
import '../../student/model/activity_page.dart';
import '../model/remote_management.dart';

class ManagementRepository {
  ManagementRepository(this._api);
  final ApiAccess _api;

  Map<String, dynamic> _map(Object? data) =>
      Map<String, dynamic>.from(data as Map);

  Future<ActivityPage<T>> _page<T>(
    String path,
    int page,
    Map<String, dynamic> filters,
    T Function(Map<String, dynamic>) decode,
  ) => _api.request(
    method: 'GET',
    path: path,
    query: {'page': page, 'limit': 20, ...filters},
    decode: (_) => throw const FormatException('Missing page metadata'),
    decodeWithMeta: (data, meta) => ActivityPage.fromJson(data, meta, decode),
  );

  Future<ManagementSnapshot> dashboard({int days = 7}) => _api.request(
    method: 'GET',
    path: Endpoints.dashboard,
    query: {'days': days},
    decode: (data) => ManagementSnapshot.fromJson(_map(data)),
  );

  Future<ActivityPage<ManagedCourseData>> courses(
    AuthUser actor,
    int page, {
    String query = '',
    String status = '',
  }) async {
    final result = await _page(Endpoints.courses, page, {
      'sort': 'newest',
      if (actor.role == AppRole.instructor) 'instructorId': actor.id,
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (status.isNotEmpty) 'status': status,
    }, ManagedCourseData.fromJson);
    if (actor.role == AppRole.instructor &&
        result.items.any((item) => item.instructorId != actor.id)) {
      throw const FormatException('Unexpected instructor course');
    }
    return result;
  }

  Future<ManagedCourseData> detail(String id) => _api.request(
    method: 'GET',
    path: Endpoints.course(id),
    decode: (data) => _course(data, id),
  );

  ManagedCourseData _course(Object? data, [String? id]) {
    final course = ManagedCourseData.fromJson(_map(data));
    if (id != null && course.id != id) {
      throw const FormatException('Unexpected course');
    }
    return course;
  }

  Future<ManagedCourseData> create(CourseDraft draft) => _api.request(
    method: 'POST',
    path: Endpoints.courses,
    body: draft.toJson(),
    decode: (data) {
      final course = _course(data);
      if (course.status != 'draft') {
        throw const FormatException('New course was not confirmed as draft');
      }
      return course;
    },
  );

  Future<ManagedCourseData> update(
    ManagedCourseData course,
    CourseDraft draft,
  ) => _api.request(
    method: 'PATCH',
    path: Endpoints.course(course.id),
    body: {...draft.toJson(), 'rev': course.rev},
    decode: (data) => _course(data, course.id),
  );

  Future<ManagedCourseData> changeStatus(String id, String status) =>
      _api.request(
        method: 'PUT',
        path: Endpoints.courseStatus(id),
        body: {'status': status},
        decode: (data) {
          final course = _course(data, id);
          if (course.status != status) {
            throw const FormatException('Course status not confirmed');
          }
          return course;
        },
      );

  Future<void> delete(String id) => _api.request<void>(
    method: 'DELETE',
    path: Endpoints.course(id),
    decode: (_) {},
  );

  Future<ActivityPage<ManagedLearner>> learners(
    String courseId,
    int page, {
    String query = '',
  }) => _page(Endpoints.courseStudents(courseId), page, {
    if (query.trim().isNotEmpty) 'q': query.trim(),
  }, ManagedLearner.fromJson);
}
