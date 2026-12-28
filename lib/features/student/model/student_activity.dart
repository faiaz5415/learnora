class LearningNote {
  const LearningNote({
    required this.id,
    required this.course,
    required this.lesson,
    required this.text,
    this.timestamp,
  });
  final String id, course, lesson, text;
  final String? timestamp;
  LearningNote withText(String value) => LearningNote(
    id: id,
    course: course,
    lesson: lesson,
    text: value,
    timestamp: timestamp,
  );
}

enum SampleOrderStatus { paid, pending, failed, cancelled }

class LearningOrder {
  const LearningOrder(
    this.id,
    this.course,
    this.amount,
    this.date,
    this.status,
  );
  final String id, course, date;
  final int amount;
  final SampleOrderStatus status;
}
