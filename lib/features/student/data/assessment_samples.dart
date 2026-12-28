import '../model/assessment.dart';

abstract final class AssessmentSamples {
  static const quiz = PracticeQuiz(
    'Flutter fundamentals quiz',
    'Flutter Foundations',
    [
      PracticeQuestion(
        'Which widget arranges its children horizontally?',
        ['Column', 'Row', 'Stack', 'ListView'],
        1,
        'Row lays out children along the horizontal axis.',
      ),
      PracticeQuestion(
        'Which widget allows content to scroll?',
        ['SizedBox', 'Padding', 'ListView', 'Align'],
        2,
        'ListView lays out its children along a scrollable axis.',
      ),
      PracticeQuestion(
        'What is the purpose of setState?',
        ['Request a rebuild', 'Store a file', 'Create a route', 'Fetch an API'],
        0,
        'setState marks the element as needing a rebuild.',
      ),
      PracticeQuestion(
        'Which widget adds space around a child?',
        ['Text', 'Icon', 'Material', 'Padding'],
        3,
        'Padding insets a child by the given amount.',
      ),
    ],
  );
  static const assignments = [
    AssignmentSample(
      title: 'Build a responsive profile card',
      course: 'Flutter Foundations',
      instructions:
          'Create a profile card with an avatar, learner name, description and action button. Ensure the layout fits narrow screens. Describe your approach and include your source or repository link.',
      maxMarks: 20,
    ),
    AssignmentSample(
      title: 'Dart basics exercise',
      course: 'Flutter Foundations',
      instructions:
          'Explain variables, functions and collections with a short example.',
      maxMarks: 10,
      grade: 8,
      feedback: 'Clear examples. Add a short explanation of null safety.',
    ),
  ];
}
