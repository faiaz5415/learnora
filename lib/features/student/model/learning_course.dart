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
  });
  final String id, title, category, level, cover, instructor, description;
  final int lessonCount, price, ratingCount, studentCount;
  final double rating;
  final int? completedLessons;
  final String? nextLesson;

  bool get enrolled => completedLessons != null;
  double get progress => lessonCount <= 0
      ? 0
      : ((completedLessons ?? 0) / lessonCount).clamp(0.0, 1.0).toDouble();
  int get percentage => (progress * 100).round();
  bool get completed =>
      enrolled && lessonCount > 0 && completedLessons! >= lessonCount;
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
