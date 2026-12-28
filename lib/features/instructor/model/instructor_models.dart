enum TeachingLessonType { video, audio, article, pdf }

class TeachingLesson {
  const TeachingLesson({
    required this.id,
    required this.title,
    required this.type,
    this.content = '',
    this.preview = false,
  });
  final String id, title, content;
  final TeachingLessonType type;
  final bool preview;
}

class TeachingLearner {
  const TeachingLearner(this.name, this.email, this.completed, this.total);
  final String name, email;
  final int completed, total;
  double get progress =>
      total == 0 ? 0 : (completed / total).clamp(0.0, 1.0).toDouble();
}

enum TeachingAssessmentType { quiz, assignment }

class TeachingAssessment {
  const TeachingAssessment({
    required this.title,
    required this.course,
    required this.type,
    required this.description,
    required this.maxMarks,
    this.waiting = 0,
    this.durationMinutes = 10,
  });
  final String title, course, description;
  final TeachingAssessmentType type;
  final int maxMarks, waiting, durationMinutes;
  bool get isQuiz => type == TeachingAssessmentType.quiz;
}

class TeachingSubmission {
  const TeachingSubmission({
    required this.name,
    required this.answer,
    required this.date,
    this.grade,
    this.feedback,
    this.late = false,
  });
  final String name, answer, date;
  final int? grade;
  final String? feedback;
  final bool late;
}
