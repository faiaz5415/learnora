import '../model/student_activity.dart';

abstract final class StudentActivitySamples {
  static const notes = [
    LearningNote(
      id: 'note-1',
      course: 'Flutter Foundations',
      lesson: 'Building your first widget tree',
      timestamp: '12:40',
      text:
          'Use Expanded when children need to share the available space in a Row.',
    ),
    LearningNote(
      id: 'note-2',
      course: 'Networking Fundamentals',
      lesson: 'IP addressing basics',
      text:
          'A subnet mask separates the network and host portions of an IPv4 address.',
    ),
  ];
  static const orders = [
    LearningOrder(
      'SAMPLE-1001',
      'Flutter Foundations',
      2500,
      '12 Dec 2026',
      SampleOrderStatus.paid,
    ),
    LearningOrder(
      'SAMPLE-1002',
      'UI Design Basics',
      1200,
      '14 Dec 2026',
      SampleOrderStatus.pending,
    ),
    LearningOrder(
      'SAMPLE-1003',
      'Mathematics for Exams',
      1500,
      '16 Dec 2026',
      SampleOrderStatus.failed,
    ),
    LearningOrder(
      'SAMPLE-1004',
      'Spoken English for Beginners',
      0,
      '17 Dec 2026',
      SampleOrderStatus.cancelled,
    ),
  ];
}
