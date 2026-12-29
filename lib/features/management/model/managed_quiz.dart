class ManagedQuiz {
  const ManagedQuiz({
    required this.id,
    required this.courseId,
    required this.title,
    required this.description,
    required this.timeLimitSeconds,
    required this.passPercent,
    required this.maxAttempts,
    required this.questionCount,
    required this.totalPoints,
  });

  final String id, courseId, title, description;
  final int? timeLimitSeconds, maxAttempts;
  final int passPercent, questionCount, totalPoints;

  factory ManagedQuiz.fromJson(Map<String, dynamic> json) => ManagedQuiz(
    id: json['id'] as String,
    courseId: json['courseId'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    timeLimitSeconds: json['timeLimitSeconds'] as int?,
    passPercent: json['passPercent'] as int,
    maxAttempts: json['maxAttempts'] as int?,
    questionCount: json['questionCount'] as int,
    totalPoints: json['totalPoints'] as int,
  );
}

class ManagedQuizQuestion {
  const ManagedQuizQuestion({
    required this.text,
    required this.options,
    required this.correct,
    required this.explanation,
    required this.points,
  });

  final String text, explanation;
  final List<String> options;
  final List<int> correct;
  final int points;

  factory ManagedQuizQuestion.fromJson(Map<String, dynamic> json) {
    final options = List<String>.from(json['options'] as List);
    final correct = List<int>.from(json['correct'] as List);
    if (options.length < 2 ||
        correct.isEmpty ||
        correct.any((index) => index < 0 || index >= options.length)) {
      throw const FormatException('Invalid quiz answer indexes');
    }
    return ManagedQuizQuestion(
      text: json['text'] as String,
      options: options,
      correct: correct,
      explanation: json['explanation'] as String,
      points: json['points'] as int,
    );
  }

  Map<String, Object> toJson() => {
    'text': text,
    'options': options,
    'correct': correct,
    'explanation': explanation,
    'points': points,
  };
}

class ManagedQuizDraft {
  const ManagedQuizDraft({
    required this.title,
    required this.description,
    required this.timeLimitSeconds,
    required this.passPercent,
    required this.maxAttempts,
    this.questions,
  });
  final String title, description;
  final int? timeLimitSeconds, maxAttempts;
  final int passPercent;
  final List<ManagedQuizQuestion>? questions;

  Map<String, Object?> toJson() => {
    'title': title,
    'description': description,
    'timeLimitSeconds': timeLimitSeconds,
    'passPercent': passPercent,
    'maxAttempts': maxAttempts,
    if (questions case final items?)
      'questions': items.map((question) => question.toJson()).toList(),
  };
}

class ManagedQuizResult {
  const ManagedQuizResult({
    required this.id,
    required this.userId,
    required this.userName,
    required this.submitted,
    required this.startedAt,
    required this.submittedAt,
    required this.score,
    required this.totalPoints,
    required this.percent,
    required this.passed,
  });
  final String id, userId, userName;
  final bool submitted;
  final DateTime startedAt;
  final DateTime? submittedAt;
  final int? score, percent;
  final int totalPoints;
  final bool? passed;

  factory ManagedQuizResult.fromJson(Map<String, dynamic> json) {
    final submitted = switch (json['status']) {
      'submitted' => true,
      'in_progress' => false,
      _ => throw const FormatException('Unknown quiz attempt status'),
    };
    final submittedAt = json['submittedAt'] as String?;
    return ManagedQuizResult(
      id: json['id'] as String,
      userId: json['userId'] as String,
      userName: json['userName'] as String,
      submitted: submitted,
      startedAt: DateTime.parse(json['startedAt'] as String),
      submittedAt: submittedAt == null ? null : DateTime.parse(submittedAt),
      score: json['score'] as int?,
      totalPoints: json['totalPoints'] as int,
      percent: json['percent'] as int?,
      passed: json['passed'] as bool?,
    );
  }
}
