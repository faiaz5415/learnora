import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/constants/custom_theme.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/navigation/bloc/role_navigation_cubit.dart';
import 'package:learnora/features/navigation/model/role_destination.dart';
import 'package:learnora/features/navigation/presentation/widgets/role_bottom_navigation_bar.dart';
import 'package:learnora/features/student/bloc/catalog_cubit.dart';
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
    final cubit = CatalogCubit();
    addTearDown(cubit.close);
    cubit.search('Flutter');
    expect(cubit.state.courses.single.title, 'Flutter Foundations');
    cubit.level('Advanced');
    expect(cubit.state.courses, isEmpty);
    cubit.resetFilters();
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
          home: const StudentShell(user: user),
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
