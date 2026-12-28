import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../navigation/presentation/widgets/sample_data_label.dart';
import '../model/learning_course.dart';
import 'widgets/course_cover.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key, required this.course});
  final LearningCourse course;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Checkout')),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: CustomButton(
          title: course.price == 0 ? 'Enroll in course' : 'Continue to payment',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Enrollment and payment will be connected in the API phase.',
              ),
            ),
          ),
        ),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        const SampleDataLabel(),
        const SizedBox(height: AppSizes.md),
        AppCard(
          child: Row(
            children: [
              SizedBox(width: 92, child: CourseCover(subject: course.cover)),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: TextFontStyle.cardTitle),
                    Text(
                      '${course.lessonCount} lessons',
                      style: TextFontStyle.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.sectionGap),
        Text('Order summary', style: TextFontStyle.sectionTitle),
        const SizedBox(height: AppSizes.md),
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Course price')),
                  Text(course.priceLabel, style: TextFontStyle.bodyStrong),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total to pay',
                      style: TextFontStyle.bodyStrong,
                    ),
                  ),
                  Text(course.priceLabel, style: TextFontStyle.headline),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.sectionGap),
        const StatusBanner(
          title: 'Access after confirmation',
          message:
              'Course access is available only after server-confirmed enrollment or payment.',
          tone: StatusTone.info,
        ),
      ],
    ),
  );
}
