import '../../auth/model/auth_session.dart';

abstract final class AdminActionPolicy {
  static bool canManage(AuthUser actor, AuthUser target) =>
      actor.role == AppRole.admin &&
      actor.isActive &&
      actor.id != target.id &&
      actor.email.trim().toLowerCase() != target.email.trim().toLowerCase();
}

class AdminDailyMetric {
  const AdminDailyMetric(this.day, this.enrollments, this.revenue);
  final String day;
  final int enrollments, revenue;
}

class AdminDashboardSnapshot {
  const AdminDashboardSnapshot({
    required this.courses,
    required this.publishedCourses,
    required this.students,
    required this.enrollments,
    required this.revenue,
    required this.completionPercent,
    required this.averageRating,
    required this.submissionsToGrade,
    required this.daily,
  });
  final int courses,
      publishedCourses,
      students,
      enrollments,
      revenue,
      submissionsToGrade;
  final double completionPercent, averageRating;
  final List<AdminDailyMetric> daily;
}
