import 'dart:io';

import 'course_page.dart';

/// No access token, signed URL or absolute path is persisted in the index.
class SavedMedia {
  const SavedMedia({
    required this.lesson,
    required this.courseTitle,
    required this.file,
    required this.bytes,
    required this.expiresAt,
    required this.resumeSeconds,
  });

  final CourseLesson lesson;
  final String courseTitle;
  final File file;
  final int bytes, resumeSeconds;
  final DateTime expiresAt;

  bool get expired => !expiresAt.isAfter(DateTime.now().toUtc());
  bool get isAudio => lesson.type == 'audio';
  String get sizeLabel => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  Map<String, dynamic> toJson() => {
    'id': lesson.id,
    'courseId': lesson.courseId,
    'courseTitle': courseTitle,
    'title': lesson.title,
    'type': lesson.type,
    'position': lesson.position,
    'durationSeconds': lesson.durationSeconds,
    'mediaId': lesson.mediaId,
    'isLocked': false,
    'isPreview': false,
    'file': file.uri.pathSegments.last,
    'bytes': bytes,
    'expiresAt': expiresAt.toIso8601String(),
    'resumeSeconds': resumeSeconds,
  };

  factory SavedMedia.fromJson(Map<String, dynamic> json, File file) =>
      SavedMedia(
        lesson: CourseLesson.fromJson(json),
        courseTitle: json['courseTitle'] as String,
        file: file,
        bytes: json['bytes'] as int,
        expiresAt: DateTime.parse(json['expiresAt'] as String),
        resumeSeconds: json['resumeSeconds'] as int,
      );
}

enum MediaDownloadPhase { downloading, saved, failed, cancelled }

class MediaDownloadTask {
  const MediaDownloadTask({
    required this.lessonId,
    required this.title,
    required this.courseTitle,
    required this.phase,
    this.received = 0,
    this.total = 0,
    this.message,
  });
  final String lessonId, title, courseTitle;
  final MediaDownloadPhase phase;
  final int received, total;
  final String? message;

  double? get fraction =>
      total > 0 ? (received / total).clamp(0.0, 1.0).toDouble() : null;
  bool get busy => phase == MediaDownloadPhase.downloading;
}
