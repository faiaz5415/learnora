import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../helpers/di.dart';
import '../../../common_widgets/status_banner.dart';
import '../bloc/activity_list_cubit.dart';
import '../model/learning_course.dart';
import '../repository/student_activity_repository.dart';
import '../repository/learning_local_repository.dart';
import 'course_detail_screen.dart';
import 'widgets/activity_list_body.dart';
import 'widgets/course_card.dart';
import 'widgets/student_detail_page.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<StudentActivityRepository>()) {
      return const StudentDetailPage(
        title: 'Wishlist',
        showSample: false,
        children: [StatusBanner(title: 'Wishlist unavailable')],
      );
    }
    final repository = locator<StudentActivityRepository>();
    return BlocProvider(
      create: (_) => ActivityListCubit<LearningCourse>(
        repository.bookmarks,
        readCache: () async {
          if (!locator.isRegistered<LearningLocalRepository>()) return null;
          final local = locator<LearningLocalRepository>();
          final session = local.sessionId;
          if (session == null) return null;
          return local.cachedCourses(session, bookmarkedOnly: true);
        },
      )..load(),
      child: ActivityListBody<LearningCourse>(
        title: 'Wishlist',
        emptyMessage: 'Save a course from its details to find it here.',
        icon: Icons.bookmark_outline,
        itemBuilder: (context, course, busy) => Column(
          children: [
            CourseCard(
              course: course,
              onTap: () async {
                final cubit = context.read<ActivityListCubit<LearningCourse>>();
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => CourseDetailScreen(course: course),
                  ),
                );
                if (!cubit.isClosed) await cubit.load();
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final cubit = context
                            .read<ActivityListCubit<LearningCourse>>();
                        if (await confirmActivityDelete(
                          context,
                          'Remove from wishlist?',
                        )) {
                          await cubit.remove(
                            () => repository.bookmark(course.id, false),
                            (item) => item.id == course.id,
                            'Removed from wishlist.',
                          );
                        }
                      },
                icon: const Icon(Icons.bookmark_remove_outlined),
                label: const Text('Remove'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
