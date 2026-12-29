import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/constants/custom_theme.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/navigation/bloc/role_navigation_cubit.dart';
import 'package:learnora/features/navigation/model/role_destination.dart';
import 'package:learnora/features/navigation/presentation/widgets/role_bottom_navigation_bar.dart';
import 'package:learnora/features/student/bloc/catalog_cubit.dart';
import 'package:learnora/features/student/data/student_ui_samples.dart';
import 'package:learnora/features/student/model/course_page.dart';
import 'package:learnora/features/student/repository/course_repository.dart';
import 'package:learnora/features/student/presentation/student_shell.dart';

void main() {
  test('role-specific navigation excludes unauthorized destinations', () async {
    final student = RoleNavigationCubit(AppRole.student);
    addTearDown(student.close);
    expect(student.destinations.length, 5);
    student.open(RoleDestination.users);
    expect(student.state, 0);
    student.open(RoleDestination.downloads);
    expect(student.state, 3);
    expect(RoleNavigationConfig.destinations(AppRole.instructor), [
      RoleDestination.dashboard,
      RoleDestination.myCourses,
      RoleDestination.assessments,
      RoleDestination.more,
    ]);
    expect(RoleNavigationConfig.destinations(AppRole.admin), [
      RoleDestination.dashboard,
      RoleDestination.users,
      RoleDestination.courses,
      RoleDestination.more,
    ]);
  });

  test('catalog filters sample courses by search and level', () async {
    final cubit = CatalogCubit(_FakeCourseRepository());
    addTearDown(cubit.close);
    cubit.search('Flutter');
    await cubit.refresh();
    expect(cubit.state.courses.single.title, 'Flutter Foundations');
    cubit.level('Advanced');
    await cubit.refresh();
    expect(cubit.state.courses, isEmpty);
    cubit.resetFilters();
    await cubit.refresh();
    expect(cubit.state.courses.single.title, 'Flutter Foundations');
  });

  testWidgets('student tabs preserve catalog search on small phones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const user = AuthUser(
      id: 'local-test',
      name: 'Test Student',
      email: 'student@example.com',
      role: AppRole.student,
      isActive: true,
    );
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: CustomTheme.light,
          home: StudentShell(user: user, repository: _FakeCourseRepository()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final dock = find.byType(RoleBottomNavigationBar);
    Finder tab(String title) =>
        find.descendant(of: dock, matching: find.text(title));
    await tester.tap(tab('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Explore courses'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'no matching course');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No courses match'), findsOneWidget);
    await tester.tap(tab('Home'));
    await tester.pumpAndSettle();
    await tester.tap(tab('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('No courses match'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeCourseRepository implements CourseRepository {
  @override
  Future<CoursePage> catalog({
    int page = 1,
    int limit = 20,
    String query = '',
    String category = '',
    String level = '',
    String sort = 'popular',
  }) async {
    final courses = StudentUiSamples.courses
        .where(
          (course) =>
              course.title.toLowerCase().contains(query.toLowerCase()) &&
              (level.isEmpty || course.level.toLowerCase() == level),
        )
        .toList();
    return CoursePage(
      courses: courses,
      page: page,
      total: courses.length,
      hasNext: false,
    );
  }

  @override
  Future<CoursePage> enrolled({
    int page = 1,
    int limit = 20,
    String query = '',
  }) async => CoursePage(
    courses: StudentUiSamples.enrolled,
    page: page,
    total: StudentUiSamples.enrolled.length,
    hasNext: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
