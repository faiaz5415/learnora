import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/helpers/di.dart';
import 'package:learnora/main.dart';

Future<void> _openApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  FlutterSecureStorage.setMockInitialValues({});
  setupLocator();
  addTearDown(() async => locator.reset());
  await tester.pumpWidget(const LearnoraApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login validates and password visibility can be toggled', (
    tester,
  ) async {
    await _openApp(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address.'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets(
    'registration is reachable and validates details on small screens',
    (tester) async {
      await _openApp(tester, size: const Size(360, 800));
      await tester.ensureVisible(find.text('Create a student account'));
      await tester.tap(find.text('Create a student account'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create student account'));
      await tester.tap(find.text('Create student account'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your full name.'), findsOneWidget);
      expect(find.text('Confirm your password.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'recovery route accepts an existing code without claiming delivery',
    (tester) async {
      await _openApp(tester);
      await tester.ensureVisible(find.text('Forgot password?'));
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'student@example.com');
      await tester.ensureVisible(find.text('I already have a reset code'));
      await tester.tap(find.text('I already have a reset code'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your reset code'), findsOneWidget);
      expect(
        find.text('Enter the 6-digit reset code for student@example.com.'),
        findsOneWidget,
      );
      expect(
        find.text('Enter the 6-digit code sent to student@example.com.'),
        findsNothing,
      );
    },
  );
}
