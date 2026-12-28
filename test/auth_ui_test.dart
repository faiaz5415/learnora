import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/helpers/di.dart';
import 'package:learnora/main.dart';
import 'package:learnora/networks/api_access.dart';

Future<void> _openApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  HttpClientAdapter? adapter,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  FlutterSecureStorage.setMockInitialValues({});
  setupLocator();
  if (adapter != null) {
    locator<ApiAccess>(instanceName: 'auth').dio.httpClientAdapter = adapter;
  }
  addTearDown(() async => locator.reset());
  await tester.pumpWidget(const LearnoraApp());
  await tester.pumpAndSettle();
}

class _AuthErrorAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final (status, code, message) = switch (options.path) {
      '/auth/login' => (
        401,
        'INVALID_CREDENTIALS',
        'Email or password is incorrect',
      ),
      '/auth/register' => (409, 'EMAIL_TAKEN', 'Email already used'),
      '/auth/reset-password' => (
        422,
        'CODE_INVALID',
        'The code is wrong or expired',
      ),
      _ => (500, 'INTERNAL_ERROR', 'Unexpected request'),
    };
    return ResponseBody.fromString(
      jsonEncode({
        'success': false,
        'error': {
          'code': code,
          'message': message,
          if (code == 'CODE_INVALID')
            'details': [
              {'field': 'code', 'message': message},
            ],
        },
      }),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _fillField(WidgetTester tester, int index, String value) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
}

Future<void> _tapText(WidgetTester tester, String title) async {
  final primary = find.widgetWithText(FilledButton, title);
  final button = primary.evaluate().isNotEmpty
      ? primary
      : find.widgetWithText(TextButton, title);
  await tester.ensureVisible(button);
  await tester.tap(button);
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

  testWidgets('login and registration errors never leak across routes', (
    tester,
  ) async {
    await _openApp(tester, adapter: _AuthErrorAdapter());
    await _fillField(tester, 0, 'student@example.test');
    await _fillField(tester, 1, 'wrong-password');
    await _tapText(tester, 'Sign in');
    expect(find.text('Email or password is incorrect'), findsOneWidget);

    await _tapText(tester, 'Create a student account');
    expect(find.text('Email or password is incorrect'), findsNothing);
    await _fillField(tester, 0, 'Test Student');
    await _fillField(tester, 1, 'student@example.test');
    await _fillField(tester, 2, 'valid-password');
    await _fillField(tester, 3, 'valid-password');
    await _tapText(tester, 'Create student account');
    expect(find.text('Email already used'), findsOneWidget);

    await _tapText(tester, 'Sign in');
    expect(find.text('Email already used'), findsNothing);
    expect(find.text('Email or password is incorrect'), findsNothing);
    await _tapText(tester, 'Create a student account');
    expect(find.text('Email already used'), findsNothing);
  });

  testWidgets('reset failure presents the server message exactly once', (
    tester,
  ) async {
    await _openApp(tester, adapter: _AuthErrorAdapter());
    await _tapText(tester, 'Forgot password?');
    await _fillField(tester, 0, 'student@example.test');
    await _tapText(tester, 'I already have a reset code');
    await _fillField(tester, 0, '123456');
    await _fillField(tester, 1, 'valid-password');
    await _tapText(tester, 'Reset password');
    expect(find.text('The code is wrong or expired'), findsOneWidget);
    expect(find.text('Unable to complete the request'), findsNothing);
    expect(
      find.textContaining('code: The code is wrong or expired'),
      findsNothing,
    );
  });

  testWidgets('keyboard viewport and scrolling keep sign-in field focus', (
    tester,
  ) async {
    await _openApp(tester, size: const Size(360, 800));
    final email = find.byType(TextFormField).first;
    await tester.showKeyboard(email);
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    final editable = tester.widget<EditableText>(
      find.byType(EditableText).first,
    );
    expect(editable.focusNode.hasFocus, isTrue);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -80),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .focusNode
          .hasFocus,
      isTrue,
    );
  });
}
