import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../../networks/dio/api_log_interceptor.dart';
import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../auth/data/session_store.dart';
import '../model/course_page.dart';
import '../model/saved_media.dart';
import 'course_repository.dart';

/// Private, session-bound, bounded downloads of the authorized original stream.
/// Incomplete files never receive an index entry; the URL is never persisted.
class MediaDownloadRepository {
  MediaDownloadRepository(
    this._sessions,
    this._courses, {
    Future<Directory> Function()? root,
    Dio? client,
  }) : _root = root ?? getApplicationCacheDirectory,
       _dio =
           client ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(seconds: 35),
               followRedirects: false,
             ),
           ) {
    if (client == null &&
        kDebugMode &&
        const bool.fromEnvironment('API_LOGS', defaultValue: true)) {
      _dio.interceptors.add(ApiLogInterceptor());
    }
  }

  final SessionStore _sessions;
  final CourseRepository _courses;
  final Future<Directory> Function() _root;
  final Dio _dio;
  static const maxFileBytes = 250 * 1024 * 1024;
  static const maxTotalBytes = 512 * 1024 * 1024;
  static const offlineWindow = Duration(hours: 24);
  final _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  MediaDownloadTask? _task;
  String? _taskSession;
  MediaDownloadTask? get task => _taskSession == sessionId ? _task : null;
  CancelToken? _cancel;
  Future<void>? _inFlight;
  String? _transferSession;
  String? _transferCourse;

  String? get sessionId => _sessions.current?.sessionId;
  bool _current(String id) => sessionId == id;
  static String _segment(String value) =>
      base64Url.encode(utf8.encode(value)).replaceAll('=', '');

  Future<Directory> _base() async => Directory(
    '${(await _root()).path}${Platform.pathSeparator}learnora-media-v1',
  );
  Future<Directory> _sessionDir(String id) async => Directory(
    '${(await _base()).path}${Platform.pathSeparator}${_segment(id)}',
  );
  Future<Directory> _lessonDir(
    String session,
    String lesson,
  ) async => Directory(
    '${(await _sessionDir(session)).path}${Platform.pathSeparator}${_segment(lesson)}',
  );
  File _file(Directory dir, String name) =>
      File('${dir.path}${Platform.pathSeparator}$name');

  void _requireSession(String id) {
    if (!_current(id)) {
      throw const ApiException(
        code: 'SESSION_CHANGED',
        message: 'Please sign in again.',
      );
    }
  }

  void _publish(MediaDownloadTask value) {
    _task = value;
    _changes.add(null);
  }

  static bool _supported(CourseLesson lesson) =>
      lesson.type == 'video' || lesson.type == 'audio';

  static String _extension(String mime, bool audio) {
    final value = mime.toLowerCase().split(';').first.trim();
    return switch (value) {
      'video/mp4' => 'mp4',
      'video/webm' => 'webm',
      'video/quicktime' => 'mov',
      'video/x-matroska' => 'mkv',
      'audio/mpeg' || 'audio/mp3' => 'mp3',
      'audio/mp4' || 'audio/x-m4a' => 'm4a',
      'audio/aac' => 'aac',
      'audio/wav' || 'audio/x-wav' => 'wav',
      'audio/ogg' || 'application/ogg' => 'ogg',
      'audio/flac' || 'audio/x-flac' => 'flac',
      'audio/webm' => 'webm',
      'application/octet-stream' => audio ? 'm4a' : 'mp4',
      _ => throw const ApiException(
        code: 'UNSUPPORTED_MEDIA',
        message: 'This media format cannot be downloaded.',
      ),
    };
  }

  Future<SavedMedia?> _read(Directory dir) async {
    try {
      final index = _file(dir, 'media.json');
      if (!await index.exists()) return null;
      final json = Map<String, dynamic>.from(
        jsonDecode(await index.readAsString()) as Map,
      );
      final name = json['file'] as String;
      if (!RegExp(r'^media\.[a-z0-9]{2,5}$').hasMatch(name)) return null;
      final saved = SavedMedia.fromJson(json, _file(dir, name));
      if (!_supported(saved.lesson) ||
          saved.bytes <= 0 ||
          saved.expired ||
          !await saved.file.exists() ||
          await saved.file.length() != saved.bytes) {
        return null;
      }
      return saved;
    } on Object {
      return null;
    }
  }

  Future<List<SavedMedia>> list(String session) async {
    if (!_current(session)) return [];
    final dir = await _sessionDir(session);
    if (!await dir.exists()) return [];
    final items = <SavedMedia>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! Directory) continue;
      final saved = await _read(entity);
      if (saved != null) {
        items.add(saved);
      } else if (!(_transferSession == session &&
          _task?.busy == true &&
          entity.path == (await _lessonDir(session, _task!.lessonId)).path)) {
        // Interrupted or expired downloads are not playable and reclaim space.
        try {
          await entity.delete(recursive: true);
        } on FileSystemException {
          /* retry later */
        }
      }
    }
    if (!_current(session)) return [];
    return items..sort((a, b) => a.lesson.title.compareTo(b.lesson.title));
  }

  Future<SavedMedia?> find(String session, String lesson) async {
    if (!_current(session)) return null;
    final saved = await _read(await _lessonDir(session, lesson));
    return _current(session) && saved?.lesson.id == lesson ? saved : null;
  }

  /// Revalidate a previously downloaded media file against the server's fresh
  /// lesson metadata. A changed mediaId invalidates the old copy.
  Future<SavedMedia?> revalidate(String session, CourseLesson lesson) async {
    final saved = await find(session, lesson.id);
    if (saved == null) return null;
    if (lesson.isLocked ||
        lesson.mediaId != saved.lesson.mediaId ||
        lesson.courseId != saved.lesson.courseId ||
        lesson.type != saved.lesson.type) {
      await remove(session, lesson.id);
      return null;
    }
    // Keep the original lease; downloading again requires fresh authorization.
    return saved;
  }

  Future<void> download(
    String session,
    String lessonId,
    String courseTitle,
    String title,
  ) {
    if (!_current(session) || _inFlight != null) return Future<void>.value();
    final cancellation = CancelToken();
    _cancel = cancellation;
    _transferSession = session;
    _taskSession = session;
    _publish(
      MediaDownloadTask(
        lessonId: lessonId,
        title: title,
        courseTitle: courseTitle,
        phase: MediaDownloadPhase.downloading,
      ),
    );
    final future = _download(
      session,
      lessonId,
      courseTitle,
      title,
      cancellation,
    );
    _inFlight = future;
    return future.whenComplete(() {
      _inFlight = null;
      _cancel = null;
      _transferSession = null;
      _transferCourse = null;
      _changes.add(null);
    });
  }

  Future<void> _download(
    String session,
    String lessonId,
    String courseTitle,
    String title,
    CancelToken cancel,
  ) async {
    Directory? dir;
    bool committed = false;
    int received = 0, total = 0;
    try {
      _requireSession(session);
      final lesson = await _courses.lesson(lessonId);
      _requireSession(session);
      final courseId = lesson.courseId;
      if (lesson.id != lessonId ||
          lesson.isLocked ||
          !_supported(lesson) ||
          courseId == null ||
          lesson.mediaId == null) {
        throw const ApiException(
          code: 'NOT_ENROLLED',
          message: 'This lesson is not available for offline download.',
        );
      }
      _transferCourse = courseId;
      final course = await _courses.detail(courseId);
      _requireSession(session);
      if (course.id != courseId || !course.enrolled) {
        throw const ApiException(
          code: 'NOT_ENROLLED',
          message: 'Enroll in this course before downloading a lesson.',
        );
      }
      if (cancel.isCancelled) throw cancel.cancelError!;
      final current = await find(session, lessonId);
      if (current != null && current.lesson.mediaId == lesson.mediaId) {
        _publish(
          MediaDownloadTask(
            lessonId: lessonId,
            title: title,
            courseTitle: courseTitle,
            phase: MediaDownloadPhase.saved,
            received: current.bytes,
            total: current.bytes,
          ),
        );
        return;
      }
      if (current != null && current.lesson.mediaId != lesson.mediaId) {
        final obsolete = await _lessonDir(session, lessonId);
        if (await obsolete.exists()) await obsolete.delete(recursive: true);
      }
      final used = (await list(
        session,
      )).fold<int>(0, (sum, item) => sum + item.bytes);
      if (used >= maxTotalBytes) {
        throw const ApiException(
          code: 'STORAGE_LIMIT',
          message: 'Offline storage is full. Remove a download first.',
        );
      }
      final target = await _lessonDir(session, lessonId);
      dir = target;
      if (await target.exists()) await target.delete(recursive: true);
      await target.create(recursive: true);
      for (var attempt = 0; attempt < 2; attempt++) {
        _requireSession(session);
        if (cancel.isCancelled) throw cancel.cancelError!;
        final playback = await _courses.playback(lessonId);
        _requireSession(session);
        if (playback.lessonId != lessonId) {
          throw const ApiException(
            code: 'INVALID_RESPONSE',
            message: 'Invalid media response.',
          );
        }
        if (playback.isExpiring) {
          if (attempt == 0) continue;
          throw const ApiException(
            code: 'MEDIA_URL_EXPIRED',
            message: 'Media authorization expired. Please retry.',
          );
        }
        final expected = playback.sizeBytes;
        if (expected > maxFileBytes || expected + used > maxTotalBytes) {
          throw const ApiException(
            code: 'STORAGE_LIMIT',
            message: 'This file exceeds the offline storage limit.',
          );
        }
        final suffix = _extension(playback.mimeType, lesson.type == 'audio');
        final partial = _file(target, 'download.part');
        final finalFile = _file(target, 'media.$suffix');
        IOSink? sink;
        try {
          // Original downloadable file, not the adaptive HLS playlist.
          final response = await _dio.get<ResponseBody>(
            playback.mediaUri().toString(),
            cancelToken: cancel,
            options: Options(
              responseType: ResponseType.stream,
              followRedirects: false,
              headers: {'Accept': 'application/octet-stream'},
            ),
          );
          if (response.statusCode != 200 || response.data == null) {
            await _discard(response.data);
            throw const ApiException(
              code: 'MEDIA_DOWNLOAD_INVALID',
              message: 'Media download did not return a complete file.',
            );
          }
          final contentType = response.headers
              .value(Headers.contentTypeHeader)
              ?.split(';')
              .first
              .toLowerCase();
          if (contentType != null &&
              !contentType.startsWith('audio/') &&
              !contentType.startsWith('video/') &&
              contentType != 'application/octet-stream' &&
              contentType != 'application/ogg') {
            await _discard(response.data);
            throw const ApiException(
              code: 'MEDIA_DOWNLOAD_INVALID',
              message: 'The server returned an unsupported download.',
            );
          }
          final length =
              int.tryParse(
                response.headers.value(Headers.contentLengthHeader) ?? '',
              ) ??
              0;
          total = expected > 0 ? expected : length;
          if ((length > 0 && expected > 0 && length != expected) ||
              total > maxFileBytes ||
              total + used > maxTotalBytes) {
            await _discard(response.data);
            throw const ApiException(
              code: 'MEDIA_DOWNLOAD_INVALID',
              message:
                  'The media size is invalid or exceeds the offline limit.',
            );
          }
          received = 0;
          sink = partial.openWrite();
          var lastUpdate = DateTime.fromMillisecondsSinceEpoch(0);
          await for (final chunk in response.data!.stream.timeout(
            const Duration(seconds: 35),
          )) {
            _requireSession(session);
            if (cancel.isCancelled) throw cancel.cancelError!;
            received += chunk.length;
            if (received > maxFileBytes ||
                received + used > maxTotalBytes ||
                (total > 0 && received > total)) {
              throw const ApiException(
                code: 'STORAGE_LIMIT',
                message: 'The download exceeds the allowed size.',
              );
            }
            sink.add(chunk);
            // Flush bounded chunks so that the full file never accumulates in memory.
            await sink.flush();
            if (DateTime.now().difference(lastUpdate) >=
                const Duration(milliseconds: 200)) {
              lastUpdate = DateTime.now();
              _publish(
                MediaDownloadTask(
                  lessonId: lessonId,
                  title: title,
                  courseTitle: courseTitle,
                  phase: MediaDownloadPhase.downloading,
                  received: received,
                  total: total,
                ),
              );
            }
          }
          await sink.close();
          sink = null;
          _requireSession(session);
          if (cancel.isCancelled) throw cancel.cancelError!;
          if (received <= 0 ||
              (total > 0 && received != total) ||
              await partial.length() != received) {
            throw const ApiException(
              code: 'MEDIA_DOWNLOAD_INVALID',
              message: 'The download is incomplete. Please retry.',
            );
          }
          await partial.rename(finalFile.path);
          final item = SavedMedia(
            lesson: lesson,
            courseTitle: courseTitle,
            file: finalFile,
            bytes: received,
            expiresAt: DateTime.now().toUtc().add(offlineWindow),
            resumeSeconds: playback.resumeAtSeconds,
          );
          final tempIndex = await _file(
            target,
            'media.tmp',
          ).writeAsString(jsonEncode(item.toJson()), flush: true);
          _requireSession(session);
          if (cancel.isCancelled) throw cancel.cancelError!;
          await tempIndex.rename(_file(target, 'media.json').path);
          committed = true;
          if (kDebugMode &&
              const bool.fromEnvironment('API_LOGS', defaultValue: true)) {
            debugPrint(
              'MEDIA DOWNLOAD SAVED | $received bytes | local file size verified',
            );
          }
          _publish(
            MediaDownloadTask(
              lessonId: lessonId,
              title: title,
              courseTitle: courseTitle,
              phase: MediaDownloadPhase.saved,
              received: received,
              total: received,
            ),
          );
          return;
        } on DioException catch (error) {
          final failure = await _streamFailure(error);
          if (error.response?.statusCode == 401 &&
              attempt == 0 &&
              !cancel.isCancelled) {
            continue;
          }
          throw failure;
        } finally {
          if (sink != null) await sink.close();
          if (await partial.exists()) await partial.delete();
        }
      }
      throw const ApiException(
        code: 'MEDIA_URL_EXPIRED',
        message: 'Media authorization expired. Please retry.',
      );
    } on Object catch (error) {
      if (error is ApiException &&
          (error.code == 'NOT_ENROLLED' ||
              {402, 403, 404}.contains(error.statusCode))) {
        try {
          final revoked = await _lessonDir(session, lessonId);
          if (await revoked.exists()) await revoked.delete(recursive: true);
        } on Object {
          /* inaccessible content remains hidden */
        }
      }
      final cancelled = cancel.isCancelled || !_current(session);
      final message = cancelled
          ? 'Download cancelled.'
          : error is ApiException
          ? ApiFeedback.message(error)
          : error is DioException
          ? ApiFeedback.message(ApiException.fromDio(error))
          : error is TimeoutException
          ? 'The download stopped because the connection was too slow. Please retry.'
          : 'Unable to download media. Check storage and connection, then retry.';
      _publish(
        MediaDownloadTask(
          lessonId: lessonId,
          title: title,
          courseTitle: courseTitle,
          phase: cancelled
              ? MediaDownloadPhase.cancelled
              : MediaDownloadPhase.failed,
          received: received,
          total: total,
          message: message,
        ),
      );
    } finally {
      if (!committed && dir != null) {
        try {
          if (await dir.exists()) await dir.delete(recursive: true);
        } on Object {
          /* reclaim on next list */
        }
      }
    }
  }

  Future<void> _discard(ResponseBody? body) async {
    if (body == null) return;
    await body.stream.listen((_) {}).cancel();
  }

  Future<ApiException> _streamFailure(DioException error) async {
    final response = error.response;
    final body = response?.data;
    if (body is ResponseBody) {
      final bytes = <int>[];
      try {
        await for (final chunk in body.stream.timeout(
          const Duration(seconds: 5),
        )) {
          if (bytes.length + chunk.length > 64 * 1024) break;
          bytes.addAll(chunk);
        }
        final json = jsonDecode(utf8.decode(bytes));
        final parsed = ApiException.fromResponse(
          Response<dynamic>(
            requestOptions: error.requestOptions,
            statusCode: response?.statusCode,
            data: json,
            headers: response?.headers,
          ),
        );
        if (parsed != null) return parsed;
      } on Object {
        /* Fall back to HTTP status. */
      }
    }
    return ApiException.fromDio(error);
  }

  void cancel(String session) {
    if (_transferSession == session) _cancel?.cancel('cancelled');
  }

  Future<void> remove(String session, String lesson) async {
    if (!_current(session)) return;
    if (_transferSession == session && _task?.lessonId == lesson) {
      cancel(session);
      await _inFlight;
    }
    final dir = await _lessonDir(session, lesson);
    if (await dir.exists()) await dir.delete(recursive: true);
    _changes.add(null);
  }

  Future<void> removeCourse(String session, String courseId) async {
    if (!_current(session)) return;
    if (_transferSession == session && _transferCourse == courseId) {
      cancel(session);
      await _inFlight;
    }
    for (final item in await list(session)) {
      if (item.lesson.courseId == courseId) {
        await remove(session, item.lesson.id);
      }
    }
  }

  Future<void> purgeSession(String session) async {
    if (_transferSession == session) {
      cancel(session);
      await _inFlight;
    }
    final dir = await _sessionDir(session);
    if (await dir.exists()) await dir.delete(recursive: true);
    if (_taskSession == session) {
      _task = null;
      _taskSession = null;
    }
    _changes.add(null);
  }

  Future<void> purgeOtherSessions(String session) async {
    if (!_current(session)) return;
    final base = await _base();
    if (!await base.exists()) return;
    final keep = (await _sessionDir(session)).path;
    await for (final entry in base.list(followLinks: false)) {
      if (!_current(session)) return;
      if (entry is Directory && entry.path != keep) {
        try {
          await entry.delete(recursive: true);
        } on FileSystemException {
          /* retry later */
        }
      }
    }
  }
}
