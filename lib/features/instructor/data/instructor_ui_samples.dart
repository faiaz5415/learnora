import '../../management/model/management_sample.dart';
import '../model/instructor_models.dart';

abstract final class InstructorUiSamples {
  static List<TeachingLesson> lessons(ManagementCourse course) => [
    const TeachingLesson(
      id: 'sample-1',
      title: 'Course introduction',
      type: TeachingLessonType.video,
      preview: true,
    ),
    TeachingLesson(
      id: 'sample-2',
      title: course.subject == 'flutter' ? 'Dart essentials' : 'Core concepts',
      type: TeachingLessonType.video,
    ),
    const TeachingLesson(
      id: 'sample-3',
      title: 'Reference handout',
      type: TeachingLessonType.pdf,
    ),
    const TeachingLesson(
      id: 'sample-4',
      title: 'Practice exercise',
      type: TeachingLessonType.article,
      content: 'Review the lesson and write a short worked example.',
    ),
  ];
  static List<TeachingLearner> learners(ManagementCourse course) =>
      course.learners == 0
      ? []
      : [
          TeachingLearner(
            'Arifa Rahman',
            'arifa@example.com',
            course.lessons ~/ 2,
            course.lessons,
          ),
          TeachingLearner(
            'Rahim Uddin',
            'rahim@example.com',
            course.lessons ~/ 4,
            course.lessons,
          ),
          TeachingLearner(
            'Nabila Ahmed',
            'nabila@example.com',
            course.lessons,
            course.lessons,
          ),
          TeachingLearner('Sakib Khan', 'sakib@example.com', 0, course.lessons),
        ];
  static const assessments = [
    TeachingAssessment(
      title: 'Build a profile screen',
      course: 'Flutter Foundations',
      type: TeachingAssessmentType.assignment,
      description:
          'Build a responsive profile card and explain the layout decisions. Include a link to your source.',
      maxMarks: 20,
      waiting: 9,
    ),
    TeachingAssessment(
      title: 'Clean a messy dataset',
      course: 'Data Analytics Essentials',
      type: TeachingAssessmentType.assignment,
      description:
          'Explain your approach to missing and duplicate values with a practical example.',
      maxMarks: 25,
      waiting: 5,
    ),
    TeachingAssessment(
      title: 'Widget basics quiz',
      course: 'Flutter Foundations',
      type: TeachingAssessmentType.quiz,
      description: 'Review foundational widgets and layouts.',
      maxMarks: 10,
      durationMinutes: 15,
    ),
  ];
  static const submissions = [
    TeachingSubmission(
      name: 'Arifa Rahman',
      answer:
          'I used Row and Column for the layout, with Flexible to support smaller screens. I added a reusable avatar widget.',
      date: '18 Dec 2026',
    ),
    TeachingSubmission(
      name: 'Rahim Uddin',
      answer:
          'I tested the layout at widths of 320 and 390 logical pixels and used scrollable content to avoid overflow.',
      date: '19 Dec 2026',
      late: true,
    ),
    TeachingSubmission(
      name: 'Nabila Ahmed',
      answer:
          'I separated the card content into reusable components and tested with larger font sizes.',
      date: '17 Dec 2026',
      grade: 8,
      feedback: 'Good use of reusable components. Add more tests.',
    ),
  ];

  static List<TeachingSubmission> submissionsFor(
    TeachingAssessment assessment,
  ) {
    if (assessment.course == 'Data Analytics Essentials') {
      return const [
        TeachingSubmission(
          name: 'Arifa Rahman',
          answer:
              'I removed duplicate rows, checked missing values and documented the columns that needed normalization.',
          date: '18 Dec 2026',
        ),
        TeachingSubmission(
          name: 'Nabila Ahmed',
          answer:
              'I replaced missing values only when justified and compared the dataset before and after cleaning.',
          date: '17 Dec 2026',
          grade: 20,
          feedback: 'Good explanation; include a comparison of row counts.',
        ),
      ];
    }
    return submissions;
  }
}
