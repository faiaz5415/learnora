class PracticeQuestion {
  const PracticeQuestion(
    this.prompt,
    this.options,
    this.correctIndex,
    this.explanation,
  );
  final String prompt, explanation;
  final List<String> options;
  final int correctIndex;
}

class PracticeQuiz {
  const PracticeQuiz(
    this.title,
    this.course,
    this.questions, {
    this.durationMinutes = 10,
  });
  final String title, course;
  final List<PracticeQuestion> questions;
  final int durationMinutes;
}

class AssignmentSample {
  const AssignmentSample({
    required this.title,
    required this.course,
    required this.instructions,
    required this.maxMarks,
    this.grade,
    this.feedback,
  });
  final String title, course, instructions;
  final int maxMarks;
  final int? grade;
  final String? feedback;
}
