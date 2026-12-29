import '../../../networks/exception_handler/api_exception.dart';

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

/// Accept JSON numbers and equivalent numeric strings, but never replace
/// a missing or malformed metric with fabricated data.
num _dashboardNumber(Object? value, String field) {
  final number = value is num
      ? value
      : value is String
      ? num.tryParse(value)
      : null;
  if (number == null || !number.isFinite) {
    throw ApiModelDecodeException(field);
  }
  return number;
}

int _dashboardCount(Object? value, String field) {
  final number = _dashboardNumber(value, field);
  if (number < 0 || number != number.toInt()) {
    throw ApiModelDecodeException(field);
  }
  return number.toInt();
}

String _dashboardText(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw ApiModelDecodeException(field);
  }
  return value;
}

Map<String, dynamic> _dashboardObject(Object? value, String field) {
  if (value is! Map<String, dynamic>) {
    throw ApiModelDecodeException(field);
  }
  return value;
}

List<dynamic> _dashboardList(Object? value, String field) {
  if (value is! List) {
    throw ApiModelDecodeException(field);
  }
  return value;
}

num? _dashboardRating(Map<String, dynamic> json, String key, String field) {
  if (!json.containsKey(key)) {
    throw ApiModelDecodeException(field);
  }
  final value = json[key];
  return value == null ? null : _dashboardNumber(value, field);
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
  final num revenue, completionPercent;
  final num? averageRating;
  factory DashboardTotals.fromJson(Map<String, dynamic> json) =>
      DashboardTotals(
        courses: _dashboardCount(json['courses'], 'totals.courses'),
        publishedCourses: _dashboardCount(
          json['publishedCourses'],
          'totals.publishedCourses',
        ),
        students: _dashboardCount(json['students'], 'totals.students'),
        enrollments: _dashboardCount(json['enrollments'], 'totals.enrollments'),
        completionPercent: _dashboardNumber(
          json['completionPercent'],
          'totals.completionPercent',
        ),
        revenue: _dashboardNumber(json['revenue'], 'totals.revenue'),
        averageRating: _dashboardRating(
          json,
          'averageRating',
          'totals.averageRating',
        ),
        submissionsToGrade: _dashboardCount(
          json['submissionsToGrade'],
          'totals.submissionsToGrade',
        ),
      );
}

class DashboardDay {
  const DashboardDay(this.date, this.enrollments, this.revenue);
  final String date;
  final int enrollments;
  final num revenue;
  factory DashboardDay.fromJson(Map<String, dynamic> json) => DashboardDay(
    _dashboardText(json['date'], 'daily.date'),
    _dashboardCount(json['enrollments'], 'daily.enrollments'),
    _dashboardNumber(json['revenue'], 'daily.revenue'),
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
  final num completionPercent, revenue;
  final num? rating;
  factory DashboardCourse.fromJson(Map<String, dynamic> json) =>
      DashboardCourse(
        _dashboardText(json['id'], 'topCourses.id'),
        _dashboardText(json['title'], 'topCourses.title'),
        _dashboardCount(json['students'], 'topCourses.students'),
        _dashboardNumber(
          json['completionPercent'],
          'topCourses.completionPercent',
        ),
        _dashboardNumber(json['revenue'], 'topCourses.revenue'),
        _dashboardRating(json, 'ratingAverage', 'topCourses.ratingAverage'),
      );
}

class ManagementSnapshot {
  const ManagementSnapshot(this.totals, this.daily, this.topCourses);
  final DashboardTotals totals;
  final List<DashboardDay> daily;
  final List<DashboardCourse> topCourses;
  factory ManagementSnapshot.fromJson(Map<String, dynamic> json) =>
      ManagementSnapshot(
        DashboardTotals.fromJson(_dashboardObject(json['totals'], 'totals')),
        _dashboardList(json['daily'], 'daily')
            .map(
              (item) =>
                  DashboardDay.fromJson(_dashboardObject(item, 'daily.item')),
            )
            .toList(growable: false),
        _dashboardList(json['topCourses'], 'topCourses')
            .map(
              (item) => DashboardCourse.fromJson(
                _dashboardObject(item, 'topCourses.item'),
              ),
            )
            .toList(growable: false),
      );
}
