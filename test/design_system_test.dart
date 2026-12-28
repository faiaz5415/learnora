import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/common_widgets/app_card.dart';
import 'package:learnora/common_widgets/custom_button.dart';
import 'package:learnora/common_widgets/skeleton_card.dart';
import 'package:learnora/common_widgets/state_view.dart';
import 'package:learnora/common_widgets/status_banner.dart';
import 'package:learnora/common_widgets/status_chip.dart';
import 'package:learnora/constants/custom_theme.dart';

Widget _testApp(Widget body) => ScreenUtilInit(
  designSize: const Size(390, 844),
  minTextAdapt: true,
  builder: (_, _) => MaterialApp(
    theme: CustomTheme.light,
    home: Scaffold(body: body),
  ),
);

void main() {
  testWidgets('shared card and reliability components fit a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _testApp(
        ListView(
          padding: const EdgeInsets.all(20),
          children: const [
            AppCard(child: Text('Flutter Foundations')),
            StatusBanner(
              title: 'Offline',
              message: 'Saved content is available.',
              tone: StatusTone.warning,
            ),
            Wrap(
              children: [
                StatusChip(label: 'Downloaded', tone: StatusTone.success),
              ],
            ),
            SkeletonCard(semanticLabel: 'Loading courses'),
            StateView(
              title: 'No downloads yet',
              message: 'Save a lesson to continue offline.',
              icon: Icons.download_outlined,
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Flutter Foundations'), findsOneWidget);
    await tester.ensureVisible(find.text('No downloads yet'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading button blocks duplicate action', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _testApp(
        CustomButton(
          title: 'Submit',
          onPressed: () => calls++,
          isLoading: true,
        ),
      ),
    );
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    expect(calls, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('status banner exposes retry action', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _testApp(
        StatusBanner(
          title: 'Offline',
          tone: StatusTone.warning,
          actionLabel: 'Retry',
          onAction: () => calls++,
        ),
      ),
    );
    await tester.tap(find.text('Retry'));
    expect(calls, 1);
  });
}
