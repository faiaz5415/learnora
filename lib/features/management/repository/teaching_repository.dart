import 'dart:io';

import 'package:dio/dio.dart';
import 'package:mime/mime.dart';

import '../../../networks/api_access.dart';
import '../../../networks/dio/auth_interceptor.dart';
import '../../../networks/endpoints.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../student/model/activity_page.dart';
import '../model/teaching_content.dart';

class TeachingRepository {
  TeachingRepository(this._api);
  final ApiAccess _api;
  static const maxUploadBytes = 250 * 1024 * 1024;

  Map<String, dynamic> _map(Object? data) =>
      Map<String, dynamic>.from(data as Map);

  ManagedLesson _lesson(Object? data, String courseId, {String? id}) {
    final lesson = ManagedLesson.fromJson(_map(data));
    if (lesson.courseId != courseId || (id != null && lesson.id != id)) {
      throw const FormatException('Lesson identity mismatch');
    }
    return lesson;
  }

  List<ManagedLesson> _lessons(Object? data, String courseId) {
    final lessons =
        (data as List).map((item) => _lesson(item, courseId)).toList()
          ..sort((a, b) => a.position.compareTo(b.position));
    if (lessons.map((item) => item.id).toSet().length != lessons.length) {
      throw const FormatException('Duplicate lessons');
    }
    return lessons;
  }

  Future<List<ManagedLesson>> lessons(String courseId) => _api.request(
    method: 'GET',
    path: Endpoints.lessons(courseId),
    decode: (data) => _lessons(data, courseId),
  );

  Future<ManagedLesson> lesson(String courseId, String id) => _api.request(
    method: 'GET',
    path: Endpoints.lesson(id),
    decode: (data) => _lesson(data, courseId, id: id),
  );

  Future<ManagedLesson> createLesson(String courseId, LessonDraft draft) =>
      _api.request(
        method: 'POST',
        path: Endpoints.lessons(courseId),
        body: draft.toJson(),
        decode: (data) => _lesson(data, courseId),
      );

  Future<ManagedLesson> updateLesson(ManagedLesson lesson, LessonDraft draft) =>
      _api.request(
        method: 'PATCH',
        path: Endpoints.lesson(lesson.id),
        body: {...draft.toJson(), 'rev': lesson.rev},
        decode: (data) => _lesson(data, lesson.courseId, id: lesson.id),
      );

  Future<void> deleteLesson(String id) => _api.request<void>(
    method: 'DELETE',
    path: Endpoints.lesson(id),
    decode: (_) {},
  );

  Future<List<ManagedLesson>> reorder(String courseId, List<String> ids) =>
      _api.request(
        method: 'PUT',
        path: Endpoints.lessonOrder(courseId),
        body: {'lessonIds': ids},
        decode: (data) {
          final result = _lessons(data, courseId);
          if (result.length != ids.length ||
              List.generate(
                ids.length,
                (i) => result[i].id == ids[i],
              ).contains(false)) {
            throw const FormatException('Order not confirmed');
          }
          return result;
        },
      );

  Future<ActivityPage<TeachingMedia>> media(int page) => _api.request(
    method: 'GET',
    path: Endpoints.media,
    query: {'page': page, 'limit': 20},
    decode: (_) => throw const FormatException('Missing pagination'),
    decodeWithMeta: (data, meta) =>
        ActivityPage.fromJson(data, meta, TeachingMedia.fromJson),
  );

  TeachingMedia _media(Object? data, {String? id}) {
    final media = TeachingMedia.fromJson(_map(data));
    if (id != null && media.id != id) {
      throw const FormatException('Media identity mismatch');
    }
    return media;
  }

  Future<TeachingMedia> mediaDetail(String id) => _api.request(
    method: 'GET',
    path: Endpoints.mediaItem(id),
    decode: (data) => _media(data, id: id),
  );

  Future<TeachingMedia> reprocess(String id) => _api.request(
    method: 'POST',
    path: Endpoints.mediaHls(id),
    decode: (data) => _media(data, id: id),
  );

  Future<void> deleteMedia(String id) => _api.request<void>(
    method: 'DELETE',
    path: Endpoints.mediaItem(id),
    decode: (_) {},
  );

  Future<TeachingMedia> upload(
    TeachingMediaFile selection, {
    required CancelToken cancel,
    String? sessionId,
    MediaKind? requiredKind,
    void Function(int, int)? onProgress,
  }) async {
    if (selection.size <= 0 || selection.size > maxUploadBytes) {
      throw const ApiException(
        code: 'FILE_TOO_LARGE',
        message: 'Choose a non-empty file up to 250 MB.',
      );
    }
    final mime = lookupMimeType(selection.name);
    final kind = switch (mime?.split('/').first) {
      'video' => MediaKind.video,
      'audio' => MediaKind.audio,
      'image' => MediaKind.image,
      _ => mime == 'application/pdf' ? MediaKind.pdf : null,
    };
    if (kind == null || (requiredKind != null && kind != requiredKind)) {
      throw const ApiException(
        code: 'UNSUPPORTED_MEDIA',
        message: 'Choose a supported file of the required type.',
      );
    }
    final MultipartFile file;
    try {
      final source = File(selection.path);
      if (!await source.exists() || await source.length() != selection.size) {
        throw const FileSystemException('Selected file changed');
      }
      file = await MultipartFile.fromFile(
        selection.path,
        filename: selection.name,
        contentType: DioMediaType.parse(mime!),
      );
    } on FileSystemException {
      throw const ApiException(
        code: 'FILE_UNAVAILABLE',
        message: 'The file is no longer available. Select it again.',
      );
    }
    if (cancel.isCancelled) {
      throw const ApiException(code: 'CANCELLED', message: 'Upload cancelled.');
    }
    return _api.request(
      method: 'POST',
      path: Endpoints.media,
      body: FormData.fromMap({'file': file}),
      options: Options(
        sendTimeout: const Duration(minutes: 10),
        receiveTimeout: const Duration(minutes: 2),
        extra: {if (sessionId != null) AuthInterceptor.sessionKey: sessionId},
      ),
      cancelToken: cancel,
      onSendProgress: onProgress,
      decode: (data) {
        final media = _media(data);
        if (media.kind != kind) {
          throw const FormatException('Unexpected media type');
        }
        return media;
      },
    );
  }
}
