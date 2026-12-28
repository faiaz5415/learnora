import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/networks/endpoints.dart';

void main() {
  test('documented roles mapped, unknown role rejected', () {
    expect(AppRole.parse('student'), AppRole.student);
    expect(AppRole.parse('instructor'), AppRole.instructor);
    expect(AppRole.parse('admin'), AppRole.admin);
    expect(() => AppRole.parse('owner'), throwsFormatException);
  });
  test('endpoint path components encoded', () {
    expect(Endpoints.lesson('a/b'), '/lessons/a%2Fb');
  });
}
