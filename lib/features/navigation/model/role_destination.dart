import 'package:flutter/material.dart';

import '../../../constants/app_colors.dart';
import '../../auth/model/auth_session.dart';

enum RoleDestination {
  home('Home', 'home'),
  learning('My Learning', 'book'),
  explore('Explore', 'compass'),
  downloads('Downloads', 'download'),
  dashboard('Dashboard', 'grid'),
  myCourses('My Courses', 'book'),
  assessments('Assessments', 'file'),
  users('Users', 'users'),
  courses('Courses', 'layers'),
  more('More', 'user');

  const RoleDestination(this.label, this.icon);
  final String label;
  final String icon;
}

abstract final class RoleNavigationConfig {
  static List<RoleDestination> destinations(AppRole role) => switch (role) {
    AppRole.student => const [
      RoleDestination.home,
      RoleDestination.learning,
      RoleDestination.explore,
      RoleDestination.downloads,
      RoleDestination.more,
    ],
    AppRole.instructor => const [
      RoleDestination.dashboard,
      RoleDestination.myCourses,
      RoleDestination.assessments,
      RoleDestination.more,
    ],
    AppRole.admin => const [
      RoleDestination.dashboard,
      RoleDestination.users,
      RoleDestination.courses,
      RoleDestination.more,
    ],
  };

  static Color accent(AppRole role) => switch (role) {
    AppRole.student => AppColors.primary,
    AppRole.instructor => AppColors.secondary,
    AppRole.admin => AppColors.adminAccent,
  };

  static Color softAccent(AppRole role) => switch (role) {
    AppRole.student => AppColors.primarySoft,
    AppRole.instructor => AppColors.secondarySoft,
    AppRole.admin => AppColors.adminAccentSoft,
  };

  static String label(AppRole role) => switch (role) {
    AppRole.student => 'Student',
    AppRole.instructor => 'Instructor',
    AppRole.admin => 'Admin',
  };
}
