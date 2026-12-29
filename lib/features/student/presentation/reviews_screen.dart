import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../auth/data/session_store.dart';
import '../bloc/activity_list_cubit.dart';
import '../model/activity_page.dart';
import '../model/learning_course.dart';
import '../repository/student_activity_repository.dart';
import 'widgets/activity_editor.dart';
import 'widgets/activity_list_body.dart';

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key, required this.course});
  final LearningCourse course;

  @override
  Widget build(BuildContext context) {
    final repository = locator<StudentActivityRepository>();
    final userId = locator<SessionStore>().current?.user.id;
    return BlocProvider(
      create: (_) => ActivityListCubit<CourseReview>(
        (page) => repository.reviews(course.id, page),
      )..load(),
      child: ActivityListBody<CourseReview>(
        title: 'Course reviews',
        emptyMessage: 'No reviews have been posted yet.',
        icon: Icons.star_outline_rounded,
        header: Text(course.title, style: TextFontStyle.cardTitle),
        bottomBuilder: (context, state) {
          final mine = state.items
              .where((review) => review.userId == userId)
              .firstOrNull;
          if (!course.enrolled ||
              userId == null ||
              state.page == 0 ||
              (state.hasNext && mine == null)) {
            return null;
          }
          return CustomButton(
            title: mine == null ? 'Write a review' : 'Edit my review',
            icon: Icons.rate_review_outlined,
            onPressed: state.busy
                ? null
                : () => _edit(context, repository, mine),
          );
        },
        itemBuilder: (context, review, busy) => AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      review.userId == userId ? 'Your review' : review.userName,
                      style: TextFontStyle.cardTitle,
                    ),
                  ),
                  if (review.userId == userId)
                    IconButton(
                      tooltip: 'Delete review',
                      onPressed: busy
                          ? null
                          : () async {
                              final cubit = context
                                  .read<ActivityListCubit<CourseReview>>();
                              if (await confirmActivityDelete(
                                context,
                                'Delete your review?',
                              )) {
                                await cubit.remove(
                                  () => repository.deleteReview(review.id),
                                  (item) => item.id == review.id,
                                  'Review deleted.',
                                );
                              }
                            },
                      icon: const Icon(Icons.delete_outline),
                    ),
                ],
              ),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= review.rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: Colors.amber,
                      size: 20,
                    ),
                  Text('  ${review.rating}/5'),
                ],
              ),
              if (review.comment?.isNotEmpty == true) Text(review.comment!),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    StudentActivityRepository repository,
    CourseReview? review,
  ) async {
    final cubit = context.read<ActivityListCubit<CourseReview>>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ActivityEditor(
          title: review == null ? 'Write a review' : 'Edit my review',
          label: 'Comment',
          initialBody: review?.comment ?? '',
          initialRating: review?.rating ?? 0,
          bodyRequired: false,
          header: course.title,
          save: (body, rating) async {
            await repository.review(course.id, rating!, body);
          },
        ),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Review saved.')));
      await cubit.load();
    }
  }
}
