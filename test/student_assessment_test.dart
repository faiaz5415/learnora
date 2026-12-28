import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/constants/custom_theme.dart';
import 'package:learnora/features/student/bloc/notes_cubit.dart';
import 'package:learnora/features/student/bloc/practice_quiz_cubit.dart';
import 'package:learnora/features/student/data/assessment_samples.dart';
import 'package:learnora/features/student/data/student_activity_samples.dart';
import 'package:learnora/features/student/presentation/practice_quiz_screen.dart';

void main() {
  test('practice quiz remembers answers and cannot finish early', () {
    final cubit = PracticeQuizCubit(AssessmentSamples.quiz);
    addTearDown(cubit.close);
    cubit.choose(1);
    cubit.goTo(1);
    cubit.choose(0);
    cubit.finish();
    expect(cubit.state.finished, isFalse);
    cubit.goTo(0);
    expect(cubit.state.answers[0], 1);
    cubit.goTo(2);
    cubit.choose(0);
    cubit.goTo(3);
    cubit.choose(3);
    cubit.finish();
    expect(cubit.state.finished, isTrue);
    expect(cubit.score, 3);
    cubit.choose(1);
    expect(cubit.score, 3);
    cubit.restart();
    expect(cubit.state.answers, isEmpty);
  });

  test('notes cubit edits local drafts without modifying sample fixtures', () {
    final cubit = NotesCubit(StudentActivitySamples.notes);
    addTearDown(cubit.close);
    cubit.add(
      course: 'Flutter Foundations',
      lesson: 'Dart essentials',
      text: '  Practice note  ',
    );
    final id = cubit.state.first.id;
    expect(cubit.state.first.text, 'Practice note');
    cubit.edit(id, 'Updated');
    expect(cubit.state.first.text, 'Updated');
    cubit.remove(id);
    expect(cubit.state.length, StudentActivitySamples.notes.length);
  });

  testWidgets('practice quiz opens inside the app and remembers selections', (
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
          home: const PracticeQuizScreen(quiz: AssessmentSamples.quiz),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start practice'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 4'), findsOneWidget);
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    expect(find.text('1 answered'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Question 2 of 4'), findsOneWidget);
    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('1 answered'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
