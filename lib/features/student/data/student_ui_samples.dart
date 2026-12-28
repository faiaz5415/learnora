import '../model/learning_course.dart';

/// UI-only fixtures. Do not treat these as actual enrollment, progress or files.
abstract final class StudentUiSamples {
  static const courses = <LearningCourse>[
    LearningCourse(
      id: 'sample-flutter',
      title: 'Flutter Foundations',
      category: 'Programming',
      level: 'Beginner',
      cover: 'flutter',
      instructor: 'Tanvir Hasan',
      lessonCount: 24,
      price: 2500,
      rating: 4.9,
      ratingCount: 312,
      studentCount: 1240,
      description:
          'Learn Dart and Flutter step by step, build responsive screens, connect to APIs and keep your learning on track.',
      completedLessons: 7,
      nextLesson: 'Building your first widget tree',
    ),
    LearningCourse(
      id: 'sample-network',
      title: 'Networking Fundamentals',
      category: 'Networking',
      level: 'Beginner',
      cover: 'network',
      instructor: 'Sadia Khan',
      lessonCount: 20,
      price: 1800,
      rating: 4.8,
      ratingCount: 204,
      studentCount: 986,
      description:
          'Build a strong foundation in computer networks, addressing, protocols, and practical troubleshooting.',
      completedLessons: 5,
      nextLesson: 'IP addressing basics',
    ),
    LearningCourse(
      id: 'sample-data',
      title: 'Data Analytics Essentials',
      category: 'Data',
      level: 'Intermediate',
      cover: 'data',
      instructor: 'Tanvir Hasan',
      lessonCount: 16,
      price: 2200,
      rating: 4.7,
      ratingCount: 158,
      studentCount: 622,
      description:
          'Turn raw data into useful insights with structured analysis, charts and real-world exercises.',
      completedLessons: 11,
      nextLesson: 'Cleaning messy data',
    ),
    LearningCourse(
      id: 'sample-business',
      title: 'Freelancing Starter Guide',
      category: 'Business',
      level: 'Beginner',
      cover: 'business',
      instructor: 'Nusrat Jahan',
      lessonCount: 16,
      price: 0,
      rating: 4.8,
      ratingCount: 91,
      studentCount: 540,
      description:
          'Get started with freelancing, develop a practical portfolio and communicate confidently with clients.',
      completedLessons: 16,
    ),
    LearningCourse(
      id: 'sample-design',
      title: 'UI Design Basics',
      category: 'Design',
      level: 'Beginner',
      cover: 'design',
      instructor: 'Nusrat Jahan',
      lessonCount: 8,
      price: 1200,
      rating: 4.8,
      ratingCount: 126,
      studentCount: 460,
      description:
          'Explore visual hierarchy, typography, spacing and design systems for mobile interfaces.',
    ),
    LearningCourse(
      id: 'sample-english',
      title: 'Spoken English for Beginners',
      category: 'Language',
      level: 'Beginner',
      cover: 'english',
      instructor: 'Sadia Khan',
      lessonCount: 18,
      price: 0,
      rating: 4.7,
      ratingCount: 89,
      studentCount: 370,
      description:
          'Practice everyday conversations and build confidence in spoken English.',
    ),
    LearningCourse(
      id: 'sample-math',
      title: 'Mathematics for Exams',
      category: 'Math',
      level: 'Advanced',
      cover: 'math',
      instructor: 'Rahim Ahmed',
      lessonCount: 20,
      price: 1500,
      rating: 4.6,
      ratingCount: 73,
      studentCount: 280,
      description:
          'Strengthen problem-solving skills with structured practice and worked examples.',
    ),
  ];

  static List<LearningCourse> get enrolled =>
      courses.where((course) => course.enrolled).toList(growable: false);
  static List<LearningCourse> get discover =>
      courses.where((course) => !course.enrolled).toList(growable: false);

  static const categories = [
    'All',
    'Programming',
    'Networking',
    'Data',
    'Design',
    'Language',
    'Business',
    'Math',
  ];
  static const levels = ['All levels', 'Beginner', 'Intermediate', 'Advanced'];

  static List<LearningLesson> lessonsFor(LearningCourse course) =>
      course.id == 'sample-flutter'
      ? const [
          LearningLesson(
            title: 'Welcome and course roadmap',
            kind: LessonKind.video,
            duration: '6:12',
            complete: true,
            preview: true,
          ),
          LearningLesson(
            title: 'Setting up your development tools',
            kind: LessonKind.video,
            duration: '14:05',
            complete: true,
          ),
          LearningLesson(
            title: 'Dart essentials',
            kind: LessonKind.video,
            duration: '22:40',
            complete: true,
          ),
          LearningLesson(
            title: 'Widget cheat sheet',
            kind: LessonKind.article,
            duration: '5 min',
            complete: true,
          ),
          LearningLesson(
            title: 'Layouts with Row and Column',
            kind: LessonKind.video,
            duration: '16:18',
            complete: true,
          ),
          LearningLesson(
            title: 'Lists that scroll smoothly',
            kind: LessonKind.video,
            duration: '15:02',
            complete: true,
          ),
          LearningLesson(
            title: 'Forms and validation',
            kind: LessonKind.video,
            duration: '19:44',
            complete: true,
          ),
          LearningLesson(
            title: 'Building your first widget tree',
            kind: LessonKind.video,
            duration: '18:24',
          ),
          LearningLesson(
            title: 'Navigation between screens',
            kind: LessonKind.video,
            duration: '17:31',
          ),
          LearningLesson(
            title: 'Developer interview',
            kind: LessonKind.audio,
            duration: '11:08',
          ),
          LearningLesson(
            title: 'State management handout',
            kind: LessonKind.pdf,
            duration: '8 pages',
          ),
        ]
      : [
          const LearningLesson(
            title: 'Course introduction',
            kind: LessonKind.video,
            duration: '8:10',
            preview: true,
          ),
          LearningLesson(
            title: course.nextLesson ?? 'Core concepts',
            kind: LessonKind.video,
            duration: '14:30',
          ),
          const LearningLesson(
            title: 'Practice and reference notes',
            kind: LessonKind.article,
            duration: '5 min',
          ),
        ];

  static const downloads = [
    DownloadSample(
      title: 'Building your first widget tree',
      course: 'Flutter Foundations',
      size: '96 MB',
      status: DownloadSampleStatus.downloaded,
      progress: 1,
    ),
    DownloadSample(
      title: 'Navigation between screens',
      course: 'Flutter Foundations',
      size: '54 MB of 88 MB',
      status: DownloadSampleStatus.downloading,
      progress: .61,
    ),
    DownloadSample(
      title: 'IP addressing basics',
      course: 'Networking Fundamentals',
      size: '41 MB of 108 MB',
      status: DownloadSampleStatus.paused,
      progress: .38,
    ),
    DownloadSample(
      title: 'Cleaning messy data',
      course: 'Data Analytics Essentials',
      size: '42 MB of 86 MB',
      status: DownloadSampleStatus.failed,
      progress: .48,
    ),
  ];
}
