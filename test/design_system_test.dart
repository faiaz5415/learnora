import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/common_widgets/custom_button.dart';
import 'package:learnora/common_widgets/status_banner.dart';
import 'package:learnora/design_system_preview.dart';

void main() {
  testWidgets('component catalog renders without small-screen overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignSystemPreviewApp());
    await tester.pump();
    expect(find.text('Learn anywhere'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No downloads yet'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading button blocks duplicate action', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomButton(
            title: 'Submit',
            onPressed: () => calls++,
            isLoading: true,
          ),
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
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: StatusBanner(
              title: 'Offline',
              tone: StatusTone.warning,
              actionLabel: 'Retry',
              onAction: () => calls++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Retry'));
    expect(calls, 1);
  });
}
