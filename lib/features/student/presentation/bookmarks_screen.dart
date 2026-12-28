import 'package:flutter/material.dart';
import '../../../common_widgets/status_banner.dart';
import '../data/student_ui_samples.dart';
import 'course_detail_screen.dart';
import 'widgets/course_card.dart';
import 'widgets/student_detail_page.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});
  @override
  Widget build(BuildContext context) => StudentDetailPage(
    title: 'Wishlist',
    children: [
      const StatusBanner(
        title: 'Sample saved courses',
        message: 'Your actual bookmarks will be loaded from your account.',
      ),
      for (final course in StudentUiSamples.discover.take(2))
        CourseCard(
          course: course,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => CourseDetailScreen(course: course),
            ),
          ),
        ),
    ],
  );
}
