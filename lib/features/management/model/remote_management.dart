class ManagedCourseData {
  const ManagedCourseData({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.level,
    required this.status,
    required this.instructorId,
    required this.instructorName,
    required this.lessonCount,
    required this.studentCount,
    required this.price,
    required this.rev,
    this.thumbnailUrl,
  });
  final String id,
      title,
      description,
      category,
      level,
      status,
      instructorId,
      instructorName;
  final String? thumbnailUrl;
  final int lessonCount, studentCount, price, rev;

  factory ManagedCourseData.fromJson(Map<String, dynamic> json) =>
      ManagedCourseData(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        category: json['category'] as String,
        level: json['level'] as String,
        status: json['status'] as String,
        instructorId: json['instructorId'] as String,
        instructorName: json['instructorName'] as String? ?? 'Instructor',
        lessonCount: (json['lessonCount'] as num).toInt(),
        studentCount: (json['studentCount'] as num).toInt(),
        price: (json['price'] as num).toInt(),
        rev: json['rev'] as int,
        thumbnailUrl: json['thumbnailUrl'] as String?,
      );
  String get statusLabel => switch (status) {
    'published' => 'Published',
    'draft' => 'Draft',
    'archived' => 'Archived',
    _ => status,
  };
  List<String> get allowedStatuses => switch (status) {
    'draft' => ['published'],
    'published' => [if (studentCount == 0) 'draft', 'archived'],
    'archived' => ['published'],
    _ => [],
  };
}

class CourseDraft {
  const CourseDraft({
    required this.title,
    required this.description,
    required this.category,
    required this.level,
    required this.price,
    this.thumbnail,
  });
  final String title, description, category, level;
  final int price;
  final String? thumbnail;
  Map<String, Object?> toJson() => {
    'title': title,
    'description': description,
    'category': category,
    'level': level,
    'price': price,
    if (thumbnail != null) 'thumbnail': thumbnail,
  };
}

class ManagedLearner {
  const ManagedLearner(
    this.id,
    this.name,
    this.email,
    this.enrolledAt,
    this.percent,
  );
  final String id, name, email;
  final DateTime enrolledAt;
  final int percent;
  factory ManagedLearner.fromJson(Map<String, dynamic> json) => ManagedLearner(
    json['id'] as String,
    json['name'] as String,
    json['email'] as String,
    DateTime.parse(json['enrolledAt'] as String),
    (json['percent'] as num).toInt(),
  );
  double get progress => (percent / 100).clamp(0.0, 1.0).toDouble();
}

class DashboardTotals {
  const DashboardTotals({
    required this.courses,
    required this.publishedCourses,
    required this.students,
    required this.enrollments,
    required this.completionPercent,
    required this.revenue,
    required this.averageRating,
    required this.submissionsToGrade,
  });
  final int courses,
      publishedCourses,
      students,
      enrollments,
      submissionsToGrade;
  final num revenue, completionPercent, averageRating;
  factory DashboardTotals.fromJson(Map<String, dynamic> json) =>
      DashboardTotals(
        courses: json['courses'] as int,
        publishedCourses: json['publishedCourses'] as int,
        students: json['students'] as int,
        enrollments: json['enrollments'] as int,
        completionPercent: json['completionPercent'] as num,
        revenue: json['revenue'] as num,
        averageRating: json['averageRating'] as num,
        submissionsToGrade: json['submissionsToGrade'] as int,
      );
}

class DashboardDay {
  const DashboardDay(this.date, this.enrollments, this.revenue);
  final String date;
  final int enrollments;
  final num revenue;
  factory DashboardDay.fromJson(Map<String, dynamic> json) => DashboardDay(
    json['date'] as String,
    json['enrollments'] as int,
    json['revenue'] as num,
  );
}

class DashboardCourse {
  const DashboardCourse(
    this.id,
    this.title,
    this.students,
    this.completionPercent,
    this.revenue,
    this.rating,
  );
  final String id, title;
  final int students;
  final num completionPercent, revenue, rating;
  factory DashboardCourse.fromJson(Map<String, dynamic> json) =>
      DashboardCourse(
        json['id'] as String,
        json['title'] as String,
        json['students'] as int,
        json['completionPercent'] as num,
        json['revenue'] as num,
        json['ratingAverage'] as num,
      );
}

class ManagementSnapshot {
  const ManagementSnapshot(this.totals, this.daily, this.topCourses);
  final DashboardTotals totals;
  final List<DashboardDay> daily;
  final List<DashboardCourse> topCourses;
  factory ManagementSnapshot.fromJson(
    Map<String, dynamic> json,
  ) => ManagementSnapshot(
    DashboardTotals.fromJson(Map<String, dynamic>.from(json['totals'] as Map)),
    (json['daily'] as List)
        .map(
          (item) =>
              DashboardDay.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false),
    (json['topCourses'] as List)
        .map(
          (item) =>
              DashboardCourse.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false),
  );
}
