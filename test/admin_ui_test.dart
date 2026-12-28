import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnora/constants/custom_theme.dart';
import 'package:learnora/features/admin/bloc/admin_courses_cubit.dart';
import 'package:learnora/features/admin/bloc/admin_directory_cubit.dart';
import 'package:learnora/features/admin/data/admin_ui_samples.dart';
import 'package:learnora/features/admin/model/admin_models.dart';
import 'package:learnora/features/admin/presentation/admin_user_detail_screen.dart';
import 'package:learnora/features/auth/model/auth_session.dart';
import 'package:learnora/features/management/model/management_sample.dart';

const _actor = AuthUser(
  id: 'admin-test',
  name: 'Test Admin',
  email: 'admin@example.com',
  role: AppRole.admin,
  isActive: true,
);

void main() {
  test('admin action policy protects self and rejects non-admin actors', () {
    expect(AdminActionPolicy.canManage(_actor, _actor), isFalse);
    const sameEmail = AuthUser(
      id: 'different-id',
      name: 'Duplicate',
      email: 'ADMIN@example.com',
      role: AppRole.admin,
      isActive: true,
    );
    expect(AdminActionPolicy.canManage(_actor, sameEmail), isFalse);
    final student = AdminUiSamples.users.first;
    expect(AdminActionPolicy.canManage(student, _actor), isFalse);
    expect(AdminActionPolicy.canManage(_actor, student), isTrue);
    final directory = AdminUiSamples.directory(_actor);
    expect(directory.first.id, _actor.id);
    expect(directory.where((user) => user.id == _actor.id).length, 1);
  });

  test('user directory combines name, role and active status filters', () {
    final cubit = AdminDirectoryCubit();
    addTearDown(cubit.close);
    final users = AdminUiSamples.directory(_actor);
    cubit.filterRole(AppRole.student);
    cubit.filterStatus(false);
    expect(cubit.state.apply(users).single.name, 'Old test account');
    cubit.search('arifa');
    expect(cubit.state.apply(users), isEmpty);
    cubit.filterStatus(true);
    expect(cubit.state.apply(users).single.name, 'Arifa Rahman');
  });

  test('course search combines instructor and status', () {
    final cubit = AdminCoursesCubit();
    addTearDown(cubit.close);
    cubit.search('Tanvir');
    cubit.filter('Draft');
    expect(
      cubit.state.apply(ManagementSamples.allCourses).single.title,
      'Advanced State Management',
    );
    cubit.filter('Archived');
    expect(cubit.state.apply(ManagementSamples.allCourses), isEmpty);
  });

  Future<void> openDetail(WidgetTester tester, AuthUser target) async {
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
          home: AdminUserDetailScreen(actor: _actor, target: target),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('admin cannot access own sensitive actions', (tester) async {
    await openDetail(tester, _actor);
    expect(find.text('Your own account is protected'), findsOneWidget);
    expect(find.text('Delete user'), findsNothing);
    expect(find.text('Change role'), findsNothing);
    expect(find.text('Deactivate account'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'delete confirmation requires explicit text and does not mutate the account',
    (tester) async {
      await openDetail(tester, AdminUiSamples.users.first);
      await tester.ensureVisible(find.text('Delete user'));
      await tester.tap(find.text('Delete user'));
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(FilledButton, 'Confirm preview');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextFormField), 'DELETE');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('Draft reviewed'), findsOneWidget);
      expect(
        find.text(
          'No server request was made. The account or course is unchanged.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
