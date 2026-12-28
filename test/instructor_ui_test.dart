import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/constants/custom_theme.dart';
import 'package:learnora/features/instructor/bloc/learner_filter_cubit.dart';
import 'package:learnora/features/instructor/bloc/lesson_draft_cubit.dart';
import 'package:learnora/features/instructor/data/instructor_ui_samples.dart';
import 'package:learnora/features/instructor/model/instructor_models.dart';
import 'package:learnora/features/instructor/presentation/instructor_course_workspace.dart';
import 'package:learnora/features/management/model/management_sample.dart';

void main() {
  final course = ManagementSamples.instructorCourses.first;

  test(
    'curriculum draft supports adding, editing, reordering and removing lessons',
    () {
      final samples = InstructorUiSamples.lessons(course);
      final cubit = LessonDraftCubit(samples);
      addTearDown(cubit.close);
      cubit.save(
        title: '  New exercise  ',
        type: TeachingLessonType.article,
        content: 'Practice',
        preview: false,
      );
      final id = cubit.state.last.id;
      expect(cubit.state.last.title, 'New exercise');
      cubit.reorder(cubit.state.length - 1, 0);
      expect(cubit.state.first.id, id);
      cubit.save(
        id: id,
        title: 'Updated exercise',
        type: TeachingLessonType.article,
        content: 'New content',
        preview: true,
      );
      expect(cubit.state.first.preview, isTrue);
      cubit.reorder(0, 2);
      expect(cubit.state[1].id, id);
      cubit.remove(id);
      expect(cubit.state.length, samples.length);
      expect(cubit.state.first.id, samples.first.id);
    },
  );

  test('learner filters support name and completion status', () {
    final cubit = LearnerFilterCubit();
    addTearDown(cubit.close);
    final learners = InstructorUiSamples.learners(course);
    cubit.filter('Completed');
    expect(cubit.state.apply(learners).single.name, 'Nabila Ahmed');
    cubit.search('rahim');
    expect(cubit.state.apply(learners), isEmpty);
    cubit.filter('In progress');
    expect(cubit.state.apply(learners).single.name, 'Rahim Uddin');
  });

  testWidgets('instructor course workspace opens the lesson manager', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: CustomTheme.light,
          home: InstructorCourseWorkspace(course: course),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manage lessons'));
    await tester.tap(find.text('Manage lessons'));
    await tester.pumpAndSettle();
    expect(find.text('Local curriculum draft'), findsOneWidget);
    expect(find.text('Add lesson'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
