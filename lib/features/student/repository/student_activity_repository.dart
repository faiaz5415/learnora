import 'dart:math';

import '../../../networks/api_access.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../model/activity_page.dart';
import '../model/learning_course.dart';

class StudentActivityRepository {
  StudentActivityRepository(this._api);
  final ApiAccess _api;

  Future<ActivityPage<T>> _page<T>(
    String path,
    int page,
    T Function(Map<String, dynamic>) decode, {
    Map<String, dynamic> filters = const {},
  }) => _api.request(
    method: 'GET',
    path: path,
    query: {'page': page, 'limit': 20, ...filters},
    decode: (_) => throw const FormatException('Missing pagination'),
    decodeWithMeta: (data, meta) => ActivityPage.fromJson(data, meta, decode),
  );

  Future<ActivityPage<LearningCourse>> bookmarks(int page) =>
      _page(Endpoints.myBookmarks, page, LearningCourse.fromJson);
  Future<void> bookmark(String courseId, bool saved) => _api.request<void>(
    method: saved ? 'PUT' : 'DELETE',
    path: Endpoints.bookmark(courseId),
    decode: (data) {
      if (saved && (data is! Map || data['courseId'] != courseId)) {
        throw const FormatException('Bookmark not confirmed');
      }
    },
  );

  Future<ActivityPage<RemoteNote>> notes(
    int page, {
    String? lessonId,
    String query = '',
  }) => _page(
    Endpoints.notes,
    page,
    RemoteNote.fromJson,
    filters: {
      if (lessonId != null) 'lessonId': lessonId,
      if (query.trim().isNotEmpty) 'q': query.trim(),
    },
  );
  Future<RemoteNote> note(String id) => _api.request(
    method: 'GET',
    path: Endpoints.note(id),
    decode: (data) =>
        RemoteNote.fromJson(Map<String, dynamic>.from(data as Map)),
  );

  // A stable ID allows a lost create response to be reconciled without duplicate notes.
  static String newNoteId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<RemoteNote> createNote({
    required String id,
    required String lessonId,
    required String body,
    int? atSeconds,
  }) async {
    try {
      return await _api.request(
        method: 'POST',
        path: Endpoints.notes,
        body: {
          'id': id,
          'lessonId': lessonId,
          'body': body,
          'atSeconds': atSeconds,
        },
        decode: (data) =>
            RemoteNote.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } on ApiException catch (error) {
      if (error.code != 'ID_TAKEN') rethrow;
      final existing = await note(id);
      if (existing.lessonId == lessonId &&
          existing.body == body &&
          existing.atSeconds == atSeconds) {
        return existing;
      }
      rethrow;
    }
  }

  Future<RemoteNote> updateNote(RemoteNote note, String body) => _api.request(
    method: 'PATCH',
    path: Endpoints.note(note.id),
    body: {'body': body, 'rev': note.rev},
    decode: (data) =>
        RemoteNote.fromJson(Map<String, dynamic>.from(data as Map)),
  );
  Future<void> deleteNote(String id) => _api.request<void>(
    method: 'DELETE',
    path: Endpoints.note(id),
    decode: (_) {},
  );

  Future<ActivityPage<CourseReview>> reviews(String courseId, int page) =>
      _page(Endpoints.reviews(courseId), page, CourseReview.fromJson);
  Future<CourseReview> review(String courseId, int rating, String comment) =>
      _api.request(
        method: 'PUT',
        path: Endpoints.review(courseId),
        body: {'rating': rating, 'comment': comment},
        decode: (data) =>
            CourseReview.fromJson(Map<String, dynamic>.from(data as Map)),
      );
  Future<void> deleteReview(String id) => _api.request<void>(
    method: 'DELETE',
    path: Endpoints.deleteReview(id),
    decode: (_) {},
  );
}
