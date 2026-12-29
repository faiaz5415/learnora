class CourseMessage {
  const CourseMessage({
    required this.id,
    required this.seq,
    required this.courseId,
    required this.userId,
    required this.userName,
    required this.body,
    required this.createdAt,
    this.clientId,
  });
  final String id, courseId, userId, userName, body;
  final String? clientId;
  final int seq;
  final DateTime createdAt;
  factory CourseMessage.fromJson(Map<String, dynamic> json) => CourseMessage(
    id: json['id'] as String,
    seq: json['seq'] as int,
    courseId: json['courseId'] as String,
    userId: json['userId'] as String,
    userName: json['userName'] as String? ?? 'Learner',
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    clientId: json['clientId'] as String?,
  );
}

class MessagePage {
  const MessagePage(this.messages, this.nextCursor, this.hasMore);
  final List<CourseMessage> messages;
  final int? nextCursor;
  final bool hasMore;
}
