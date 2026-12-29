class LearningCourse {
  const LearningCourse({
    required this.id,
    required this.title,
    required this.category,
    required this.level,
    required this.cover,
    required this.instructor,
    required this.lessonCount,
    required this.price,
    required this.rating,
    required this.ratingCount,
    required this.studentCount,
    required this.description,
    this.completedLessons,
    this.nextLesson,
    this.thumbnailUrl,
    this.isEnrolled,
    this.isBookmarked,
    this.progressPercent,
    this.status = 'published',
    this.isRemote = false,
  });
  final String id, title, category, level, cover, instructor, description;
  final int lessonCount, price, ratingCount, studentCount;
  final double rating;
  final int? completedLessons;
  final String? nextLesson;

  final String? thumbnailUrl;
  final bool? isEnrolled, isBookmarked;
  final int? progressPercent;
  final String status;
  final bool isRemote;

  factory LearningCourse.fromJson(Map<String, dynamic> json, {int? percent}) {
    final level = json['level'] as String;
    return LearningCourse(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      level: level.isEmpty
          ? level
          : level[0].toUpperCase() + level.substring(1),
      cover: '',
      instructor: json['instructorName'] as String? ?? 'Instructor',
      lessonCount: (json['lessonCount'] as num).toInt(),
      price: (json['price'] as num).toInt(),
      rating: (json['ratingAverage'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num).toInt(),
      studentCount: (json['studentCount'] as num).toInt(),
      description: json['description'] as String? ?? '',
      thumbnailUrl: json['thumbnailUrl'] as String?,
      isEnrolled: json['isEnrolled'] as bool,
      isBookmarked: json['isBookmarked'] as bool?,
      progressPercent: percent,
      status: json['status'] as String,
      isRemote: true,
    );
  }

  LearningCourse withEnrollment(bool enrolled) => LearningCourse(
    id: id,
    title: title,
    category: category,
    level: level,
    cover: cover,
    instructor: instructor,
    lessonCount: lessonCount,
    price: price,
    rating: rating,
    ratingCount: ratingCount,
    studentCount: studentCount,
    description: description,
    thumbnailUrl: thumbnailUrl,
    isEnrolled: enrolled,
    isBookmarked: isBookmarked,
    progressPercent: enrolled ? progressPercent : null,
    isRemote: isRemote,
    status: status,
  );

  LearningCourse withProgress(int percent) => LearningCourse(
    id: id,
    title: title,
    category: category,
    level: level,
    cover: cover,
    instructor: instructor,
    lessonCount: lessonCount,
    price: price,
    rating: rating,
    ratingCount: ratingCount,
    studentCount: studentCount,
    description: description,
    thumbnailUrl: thumbnailUrl,
    isEnrolled: isEnrolled,
    isBookmarked: isBookmarked,
    progressPercent: percent,
    status: status,
    isRemote: isRemote,
  );

  LearningCourse withBookmark(bool saved) => LearningCourse(
    id: id,
    title: title,
    category: category,
    level: level,
    cover: cover,
    instructor: instructor,
    lessonCount: lessonCount,
    price: price,
    rating: rating,
    ratingCount: ratingCount,
    studentCount: studentCount,
    description: description,
    thumbnailUrl: thumbnailUrl,
    isEnrolled: isEnrolled,
    isBookmarked: saved,
    progressPercent: progressPercent,
    completedLessons: completedLessons,
    nextLesson: nextLesson,
    status: status,
    isRemote: isRemote,
  );

  bool get enrolled => isEnrolled ?? (completedLessons != null);
  bool get hasProgress => progressPercent != null || completedLessons != null;
  double get progress => progressPercent != null
      ? (progressPercent! / 100).clamp(0.0, 1.0).toDouble()
      : lessonCount <= 0
      ? 0
      : ((completedLessons ?? 0) / lessonCount).clamp(0.0, 1.0).toDouble();
  int get percentage => (progress * 100).round();
  bool get completed => enrolled && hasProgress && percentage >= 100;
  String get priceLabel => price == 0 ? 'Free' : '\u09B3$price';
}

enum LessonKind { video, audio, article, pdf }

class LearningLesson {
  const LearningLesson({
    required this.title,
    required this.kind,
    required this.duration,
    this.complete = false,
    this.preview = false,
  });
  final String title, duration;
  final LessonKind kind;
  final bool complete, preview;
}

enum DownloadSampleStatus { downloaded, downloading, paused, failed }

class DownloadSample {
  const DownloadSample({
    required this.title,
    required this.course,
    required this.size,
    required this.status,
    required this.progress,
  });
  final String title, course, size;
  final DownloadSampleStatus status;
  final double progress;
}
