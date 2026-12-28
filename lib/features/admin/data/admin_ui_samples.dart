import '../../auth/model/auth_session.dart';
import '../model/admin_models.dart';

abstract final class AdminUiSamples {
  static const users = [
    AuthUser(
      id: 'sample-arifa',
      name: 'Arifa Rahman',
      email: 'arifa@example.com',
      role: AppRole.student,
      isActive: true,
    ),
    AuthUser(
      id: 'sample-tanvir',
      name: 'Tanvir Hasan',
      email: 'tanvir@example.com',
      role: AppRole.instructor,
      isActive: true,
    ),
    AuthUser(
      id: 'sample-rahim',
      name: 'Rahim Uddin',
      email: 'rahim@example.com',
      role: AppRole.student,
      isActive: true,
    ),
    AuthUser(
      id: 'sample-sharmin',
      name: 'Sharmin Akter',
      email: 'sharmin@example.com',
      role: AppRole.admin,
      isActive: true,
    ),
    AuthUser(
      id: 'sample-old',
      name: 'Old test account',
      email: 'test@example.com',
      role: AppRole.student,
      isActive: false,
    ),
  ];

  static List<AuthUser> directory(AuthUser actor) => [
    actor,
    ...users.where((user) => AdminActionPolicy.canManage(actor, user)),
  ];
  static const dashboard = AdminDashboardSnapshot(
    courses: 46,
    publishedCourses: 38,
    students: 8412,
    enrollments: 12930,
    revenue: 460000,
    completionPercent: 41,
    averageRating: 4.8,
    submissionsToGrade: 31,
    daily: [
      AdminDailyMetric('Mon', 58, 14500),
      AdminDailyMetric('Tue', 84, 22000),
      AdminDailyMetric('Wed', 71, 18000),
      AdminDailyMetric('Thu', 96, 26000),
      AdminDailyMetric('Fri', 65, 17000),
      AdminDailyMetric('Sat', 112, 31000),
      AdminDailyMetric('Sun', 90, 24500),
    ],
  );
}
