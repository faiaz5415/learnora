typedef Json = Map<String, dynamic>;

class RemoteQuiz {
  const RemoteQuiz({
    required this.id,
    required this.title,
    required this.description,
    required this.timeLimitSeconds,
    required this.passPercent,
    required this.maxAttempts,
    required this.questionCount,
    required this.totalPoints,
    required this.attemptsUsed,
    this.bestPercent,
    this.passed,
  });
  final String id, title, description;
  final int? timeLimitSeconds, maxAttempts;
  final int passPercent, questionCount, totalPoints, attemptsUsed;
  String get attemptsLabel => maxAttempts == null
      ? '$attemptsUsed used (unlimited)'
      : '$attemptsUsed/$maxAttempts used';
  final num? bestPercent;
  final bool? passed;
  factory RemoteQuiz.fromJson(Json json) => RemoteQuiz(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    timeLimitSeconds: json['timeLimitSeconds'] as int?,
    passPercent: json['passPercent'] as int,
    maxAttempts: json['maxAttempts'] as int?,
    questionCount: json['questionCount'] as int,
    totalPoints: json['totalPoints'] as int,
    attemptsUsed: json['attemptsUsed'] as int? ?? 0,
    bestPercent: json['bestPercent'] as num?,
    passed: json['passed'] as bool?,
  );
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.text,
    required this.options,
    required this.points,
    required this.isMultiple,
    this.correct,
    this.explanation,
  });
  final String id, text;
  final List<String> options;
  final int points;
  final bool isMultiple;
  final List<int>? correct;
  final String? explanation;
  factory QuizQuestion.fromJson(Json json, {required bool submitted}) =>
      QuizQuestion(
        id: json['id'] as String,
        text: json['text'] as String,
        options: List<String>.from(json['options'] as List),
        points: json['points'] as int,
        isMultiple: json['isMultiple'] as bool,
        correct: submitted && json['correct'] is List
            ? List<int>.from(json['correct'] as List)
            : null,
        explanation: submitted ? json['explanation'] as String? : null,
      );
}

class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.quizId,
    required this.status,
    required this.serverTime,
    required this.expiresAt,
    required this.answers,
    required this.questions,
    this.score,
    this.totalPoints,
    this.percent,
    this.passed,
  });
  final String id, quizId, status;
  final DateTime serverTime;
  final DateTime? expiresAt;
  final Map<String, List<int>> answers;
  final List<QuizQuestion> questions;
  final num? score, totalPoints, percent;
  final bool? passed;
  bool get submitted => status == 'submitted';
  bool get running => status == 'in_progress';
  factory QuizAttempt.fromJson(Json json) {
    final status = json['status'] as String;
    final expires = json['expiresAt'] as String?;
    if (status != 'in_progress' && status != 'submitted') {
      throw const FormatException('Unknown attempt status');
    }
    return QuizAttempt(
      id: json['id'] as String,
      quizId: json['quizId'] as String,
      status: status,
      serverTime: DateTime.parse(json['serverTime'] as String),
      expiresAt: expires == null ? null : DateTime.parse(expires),
      score: status == 'submitted' ? json['score'] as num? : null,
      totalPoints: json['totalPoints'] as num?,
      percent: status == 'submitted' ? json['percent'] as num? : null,
      passed: status == 'submitted' ? json['passed'] as bool? : null,
      answers: {
        for (final item in (json['answers'] as List? ?? []))
          (item as Map)['questionId'] as String: List<int>.from(
            item['selected'] as List,
          ),
      },
      questions: (json['questions'] as List? ?? [])
          .map(
            (item) => QuizQuestion.fromJson(
              Map<String, dynamic>.from(item as Map),
              submitted: status == 'submitted',
            ),
          )
          .toList(growable: false),
    );
  }
  Duration? get serverRemaining => expiresAt?.difference(serverTime);
}

class RemoteSubmission {
  const RemoteSubmission({
    required this.id,
    required this.assignmentId,
    required this.status,
    required this.isLate,
    required this.submittedAt,
    this.text,
    this.fileName,
    this.fileSizeBytes,
    this.fileUrl,
    this.score,
    this.feedback,
  });
  final String id, assignmentId, status;
  final bool isLate;
  final DateTime submittedAt;
  final String? text, fileName, fileUrl, feedback;
  final int? fileSizeBytes;
  final num? score;
  bool get graded => status == 'graded';
  factory RemoteSubmission.fromJson(Json json) => RemoteSubmission(
    id: json['id'] as String,
    assignmentId: json['assignmentId'] as String,
    status: json['status'] as String,
    isLate: json['isLate'] as bool,
    submittedAt: DateTime.parse(json['submittedAt'] as String),
    text: json['text'] as String?,
    fileName: json['fileName'] as String?,
    fileSizeBytes: json['fileSizeBytes'] as int?,
    fileUrl: json['fileUrl'] as String?,
    score: json['score'] as num?,
    feedback: json['feedback'] as String?,
  );
}

class RemoteAssignment {
  const RemoteAssignment({
    required this.id,
    required this.title,
    required this.instructions,
    required this.maxScore,
    this.dueAt,
    this.submission,
  });
  final String id, title, instructions;
  final num maxScore;
  final DateTime? dueAt;
  final RemoteSubmission? submission;
  factory RemoteAssignment.fromJson(Json json) => RemoteAssignment(
    id: json['id'] as String,
    title: json['title'] as String,
    instructions: json['instructions'] as String? ?? '',
    maxScore: json['maxScore'] as num,
    dueAt: json['dueAt'] == null
        ? null
        : DateTime.parse(json['dueAt'] as String),
    submission: json['mySubmission'] == null
        ? null
        : RemoteSubmission.fromJson(
            Map<String, dynamic>.from(json['mySubmission'] as Map),
          ),
  );
  RemoteAssignment withSubmission(RemoteSubmission value) => RemoteAssignment(
    id: id,
    title: title,
    instructions: instructions,
    maxScore: maxScore,
    dueAt: dueAt,
    submission: value,
  );
}

class AssignmentAttachment {
  const AssignmentAttachment({
    required this.path,
    required this.name,
    required this.size,
  });
  final String path, name;
  final int size;
}
