class ManagementCourse {
  const ManagementCourse(
    this.title,
    this.subject,
    this.instructor,
    this.lessons,
    this.learners,
    this.status,
  );
  final String title, subject, instructor, status;
  final int lessons, learners;
}

class ManagementUser {
  const ManagementUser(this.name, this.email, this.role, {this.active = true});
  final String name, email, role;
  final bool active;
}

abstract final class ManagementSamples {
  static const instructorCourses = [
    ManagementCourse(
      'Flutter Foundations',
      'flutter',
      'Tanvir Hasan',
      24,
      1240,
      'Published',
    ),
    ManagementCourse(
      'Data Analytics Essentials',
      'data',
      'Tanvir Hasan',
      16,
      622,
      'Published',
    ),
    ManagementCourse(
      'Advanced State Management',
      'flutter',
      'Tanvir Hasan',
      6,
      0,
      'Draft',
    ),
  ];
  static const allCourses = [
    ...instructorCourses,
    ManagementCourse(
      'Networking Fundamentals',
      'network',
      'Sadia Khan',
      20,
      986,
      'Published',
    ),
    ManagementCourse(
      'UI Design Basics',
      'design',
      'Nusrat Jahan',
      8,
      460,
      'Published',
    ),
    ManagementCourse(
      'Legacy Excel Course',
      'data',
      'Rahim Ahmed',
      12,
      48,
      'Archived',
    ),
  ];
  static const users = [
    ManagementUser('Arifa Rahman', 'arifa@example.com', 'Student'),
    ManagementUser('Tanvir Hasan', 'tanvir@example.com', 'Instructor'),
    ManagementUser('Rahim Uddin', 'rahim@example.com', 'Student'),
    ManagementUser('Sharmin Akter', 'sharmin@example.com', 'Admin'),
    ManagementUser(
      'Old test account',
      'test@example.com',
      'Student',
      active: false,
    ),
  ];
}
