import '../../../networks/endpoints.dart';

class LessonProgress {
  const LessonProgress({
    required this.lessonId,
    required this.positionSeconds,
    required this.status,
    required this.updatedAt,
  });
  final String lessonId, status;
  final int positionSeconds;
  final DateTime updatedAt;
  bool get completed => status == 'completed';

  factory LessonProgress.fromJson(Map<String, dynamic> json) => LessonProgress(
    lessonId: json['lessonId'] as String,
    positionSeconds: (json['positionSeconds'] as num).toInt(),
    status: json['status'] as String,
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}

class CourseProgress {
  const CourseProgress({
    required this.courseId,
    required this.totalLessons,
    required this.completedLessons,
    required this.percent,
    required this.lessons,
  });
  final String courseId;
  final int totalLessons, completedLessons, percent;
  final Map<String, LessonProgress> lessons;

  factory CourseProgress.fromJson(Map<String, dynamic> json) => CourseProgress(
    courseId: json['courseId'] as String,
    totalLessons: (json['totalLessons'] as num).toInt(),
    completedLessons: (json['completedLessons'] as num).toInt(),
    percent: (json['percent'] as num).toInt(),
    lessons: Map.unmodifiable({
      for (final row in json['lessons'] as List)
        (row as Map)['lessonId'] as String: LessonProgress.fromJson(
          Map<String, dynamic>.from(row),
        ),
    }),
  );
}

class LessonPlayback {
  const LessonPlayback({
    required this.lessonId,
    required this.kind,
    required this.mimeType,
    required this.url,
    required this.expiresAt,
    required this.resumeAtSeconds,
    required this.durationSeconds,
    this.hlsUrl,
    this.sizeBytes = 0,
  });
  final String lessonId, kind, mimeType, url;
  final String? hlsUrl;
  final DateTime expiresAt;
  final int resumeAtSeconds, durationSeconds, sizeBytes;

  bool get isExpiring =>
      !expiresAt.isAfter(DateTime.now().add(const Duration(seconds: 15)));

  Uri mediaUri({bool adaptive = false}) {
    final candidate = adaptive && hlsUrl?.trim().isNotEmpty == true
        ? hlsUrl!
        : url;
    final base = Uri.parse('${Endpoints.baseUrl}/');
    if (candidate.trim().isEmpty) {
      throw const FormatException('Missing media URL');
    }
    final uri = candidate.startsWith('api/')
        ? base.resolve('/$candidate')
        : base.resolve(candidate);
    if (!uri.hasAuthority ||
        uri.userInfo.isNotEmpty ||
        (uri.scheme != 'https' &&
            !(base.scheme == 'http' && uri.origin == base.origin))) {
      throw const FormatException('Invalid media URL');
    }
    return uri;
  }

  factory LessonPlayback.fromJson(Map<String, dynamic> json) => LessonPlayback(
    lessonId: json['lessonId'] as String,
    kind: json['kind'] as String,
    mimeType: json['mimeType'] as String,
    url: json['url'] as String,
    hlsUrl: json['hlsUrl'] as String?,
    sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
    expiresAt: DateTime.parse(json['urlExpiresAt'] as String),
    resumeAtSeconds: (json['resumeAtSeconds'] as num).toInt(),
    durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
  );
}
