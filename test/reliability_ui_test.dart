import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/common_widgets/recoverable_content.dart';
import 'package:learnora/common_widgets/skeleton_card.dart';
import 'package:learnora/constants/custom_theme.dart';
import 'package:learnora/features/auth/model/auth_failure.dart';
import 'package:learnora/features/auth/presentation/widgets/auth_failure_banner.dart';
import 'package:learnora/features/student/data/assessment_samples.dart';
import 'package:learnora/features/student/presentation/assignment_screen.dart';

Future<void> open(WidgetTester tester, Widget body) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: CustomTheme.light, home: body),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'cached failure keeps existing content and exposes an explicit retry',
    (tester) async {
      final phase = ValueNotifier(ContentPhase.ready);
      addTearDown(phase.dispose);
      var retries = 0;
      await open(
        tester,
        Scaffold(
          body: ValueListenableBuilder<ContentPhase>(
            valueListenable: phase,
            builder: (_, value, _) => RecoverableContent(
              phase: value,
              cachedContent: true,
              onRetry: () => retries++,
              content: const TextField(),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Keep my place');
      phase.value = ContentPhase.failed;
      await tester.pumpAndSettle();
      expect(find.text('Unable to load'), findsOneWidget);
      expect(find.text('Keep my place'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
    },
  );

  testWidgets(
    'loading and offline-without-cache do not expose unverified content',
    (tester) async {
      final phase = ValueNotifier(ContentPhase.loading);
      addTearDown(phase.dispose);
      await open(
        tester,
        Scaffold(
          body: ValueListenableBuilder<ContentPhase>(
            valueListenable: phase,
            builder: (_, value, _) => RecoverableContent(
              phase: value,
              content: const Text('Cached lesson'),
            ),
          ),
        ),
      );
      expect(find.byType(SkeletonCard), findsNWidgets(3));
      expect(find.text('Cached lesson'), findsNothing);
      phase.value = ContentPhase.offlineNoCache;
      await tester.pumpAndSettle();
      expect(find.text('No saved content'), findsOneWidget);
      expect(find.text('Cached lesson'), findsNothing);
    },
  );

  testWidgets('assignment draft can be kept or explicitly discarded', (
    tester,
  ) async {
    await open(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => AssignmentScreen(
                    assignment: AssessmentSamples.assignments.first,
                  ),
                ),
              ),
              child: const Text('Open assignment'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open assignment'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextFormField));
    await tester.enterText(find.byType(TextFormField), 'My draft answer');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('My draft answer'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open assignment'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('network error renders a connection-specific recovery message', (
    tester,
  ) async {
    await open(
      tester,
      const Scaffold(
        body: AuthFailureBanner(
          message: 'connection failure',
          failure: AuthFailureKind.connection,
        ),
      ),
    );
    expect(find.text('Connection unavailable'), findsOneWidget);
    expect(
      find.text('Check your internet connection and try signing in again.'),
      findsOneWidget,
    );
  });
}
