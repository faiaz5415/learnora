enum TeachingContentType { video, audio, article, pdf }

class ManagedLesson {
  const ManagedLesson({
    required this.id,
    required this.courseId,
    required this.title,
    required this.type,
    required this.position,
    required this.preview,
    required this.rev,
    this.content,
    this.mediaId,
    this.durationSeconds,
  });
  final String id, courseId, title;
  final TeachingContentType type;
  final int position, rev;
  final bool preview;
  final String? content, mediaId;
  final int? durationSeconds;
  factory ManagedLesson.fromJson(Map<String, dynamic> json) => ManagedLesson(
    id: json['id'] as String,
    courseId: json['courseId'] as String,
    title: json['title'] as String,
    type: TeachingContentType.values.firstWhere(
      (type) => type.name == json['type'],
      orElse: () => throw const FormatException('Unknown lesson type'),
    ),
    position: json['position'] as int,
    preview: json['isPreview'] as bool,
    rev: json['rev'] as int,
    content: json['content'] as String?,
    mediaId: json['mediaId'] as String?,
    durationSeconds: json['durationSeconds'] as int?,
  );
}

class LessonDraft {
  const LessonDraft({
    required this.title,
    required this.type,
    required this.preview,
    this.content,
    this.mediaId,
    this.durationSeconds,
  });
  final String title;
  final TeachingContentType type;
  final bool preview;
  final String? content, mediaId;
  final int? durationSeconds;
  Map<String, Object?> toJson() => {
    'title': title,
    'type': type.name,
    'isPreview': preview,
    'content': content,
    'mediaId': mediaId,
    'durationSeconds': durationSeconds,
  };
}

enum MediaKind { video, audio, image, pdf }

class TeachingMedia {
  const TeachingMedia({
    required this.id,
    required this.kind,
    required this.mimeType,
    required this.fileName,
    required this.sizeBytes,
    required this.path,
    required this.hlsStatus,
    required this.createdAt,
  });
  final String id, mimeType, fileName, path, hlsStatus;
  final MediaKind kind;
  final int sizeBytes;
  final DateTime createdAt;
  factory TeachingMedia.fromJson(Map<String, dynamic> json) => TeachingMedia(
    id: json['id'] as String,
    kind: MediaKind.values.firstWhere(
      (kind) => kind.name == json['kind'],
      orElse: () => throw const FormatException('Unknown media kind'),
    ),
    mimeType: json['mimeType'] as String,
    fileName: json['fileName'] as String,
    sizeBytes: json['sizeBytes'] as int,
    path: json['path'] as String,
    hlsStatus: json['hlsStatus'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
  bool get processing =>
      const {'pending', 'queued', 'processing'}.contains(hlsStatus);
  String get sizeLabel => sizeBytes >= 1024 * 1024
      ? '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
}

class TeachingMediaFile {
  const TeachingMediaFile({
    required this.name,
    required this.path,
    required this.size,
  });
  final String name, path;
  final int size;
}
