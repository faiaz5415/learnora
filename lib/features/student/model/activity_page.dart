class ActivityPage<T> {
  const ActivityPage(this.items, this.page, this.hasNext);
  final List<T> items;
  final int page;
  final bool hasNext;

  factory ActivityPage.fromJson(
    Object? data,
    Object? meta,
    T Function(Map<String, dynamic>) decode,
  ) {
    final pagination = meta as Map;
    return ActivityPage(
      (data as List)
          .map((item) => decode(Map<String, dynamic>.from(item as Map)))
          .toList(growable: false),
      pagination['page'] as int,
      pagination['hasNext'] as bool,
    );
  }
}

class RemoteNote {
  const RemoteNote({
    required this.id,
    required this.lessonId,
    required this.body,
    required this.rev,
    required this.updatedAt,
    this.atSeconds,
  });
  final String id, lessonId, body;
  final int rev;
  final int? atSeconds;
  final DateTime updatedAt;
  factory RemoteNote.fromJson(Map<String, dynamic> json) => RemoteNote(
    id: json['id'] as String,
    lessonId: json['lessonId'] as String,
    body: json['body'] as String,
    rev: json['rev'] as int,
    atSeconds: json['atSeconds'] as int?,
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
  String get timestamp => atSeconds == null
      ? ''
      : '${atSeconds! ~/ 60}:${(atSeconds! % 60).toString().padLeft(2, '0')}';
}

class CourseReview {
  const CourseReview({
    required this.id,
    required this.courseId,
    required this.userId,
    required this.userName,
    required this.rating,
    this.comment,
  });
  final String id, courseId, userId, userName;
  final int rating;
  final String? comment;
  factory CourseReview.fromJson(Map<String, dynamic> json) => CourseReview(
    id: json['id'] as String,
    courseId: json['courseId'] as String,
    userId: json['userId'] as String,
    userName: json['userName'] as String,
    rating: json['rating'] as int,
    comment: json['comment'] as String?,
  );
}
