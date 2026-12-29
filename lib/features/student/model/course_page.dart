import 'learning_course.dart';

class CoursePage {
  const CoursePage({
    required this.courses,
    required this.page,
    required this.total,
    required this.hasNext,
  });
  final List<LearningCourse> courses;
  final int page, total;
  final bool hasNext;

  factory CoursePage.fromJson(
    Object? data,
    Object? meta, {
    bool enrolled = false,
  }) {
    final pagination = Map<String, dynamic>.from(meta as Map);
    final courses = (data as List)
        .map((item) {
          final json = Map<String, dynamic>.from(item as Map);
          if (!enrolled) return LearningCourse.fromJson(json);
          return LearningCourse.fromJson(
            Map<String, dynamic>.from(json['course'] as Map),
            percent: (json['percent'] as num).toInt(),
          ).withEnrollment(true);
        })
        .toList(growable: false);
    return CoursePage(
      courses: courses,
      page: pagination['page'] as int,
      total: pagination['total'] as int,
      hasNext: pagination['hasNext'] as bool,
    );
  }
}

class CourseLesson {
  const CourseLesson({
    required this.id,
    required this.title,
    required this.type,
    required this.position,
    required this.durationSeconds,
    required this.isLocked,
    required this.isPreview,
    this.content,
    this.mediaId,
    this.courseId,
  });
  final String id, title, type;
  final int position, durationSeconds;
  final bool isLocked, isPreview;
  final String? content, mediaId, courseId;

  factory CourseLesson.fromJson(Map<String, dynamic> json) => CourseLesson(
    id: json['id'] as String,
    title: json['title'] as String,
    type: json['type'] as String,
    position: (json['position'] as num).toInt(),
    durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
    isLocked: json['isLocked'] as bool,
    isPreview: json['isPreview'] as bool,
    content: json['content'] as String?,
    mediaId: json['mediaId'] as String?,
    courseId: json['courseId'] as String?,
  );

  String get durationLabel => durationSeconds <= 0
      ? type
      : '${durationSeconds ~/ 60}:${(durationSeconds % 60).toString().padLeft(2, '0')}';
}
