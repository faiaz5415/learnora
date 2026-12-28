import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/helpers/di.dart';
import 'package:learnora/main.dart';

void main() {
  testWidgets('signed-out launch renders the login screen', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    setupLocator();
    addTearDown(() async => locator.reset());
    await tester.pumpWidget(const LearnoraApp());
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Learnora'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
