import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../../../helpers/payment_browser.dart';
import '../../../networks/realtime/realtime_service.dart';
import '../bloc/commerce_cubit.dart';
import '../model/commerce.dart';
import '../model/learning_course.dart';
import '../repository/commerce_repository.dart';
import 'widgets/course_cover.dart';
import 'widgets/order_summary.dart';
import 'widgets/student_detail_page.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key, required this.course});
  final LearningCourse course;

  @override
  Widget build(BuildContext context) {
    if (!course.isRemote || !locator.isRegistered<CommerceRepository>()) {
      return const StudentDetailPage(
        title: 'Checkout',
        showSample: false,
        children: [
          StatusBanner(
            title: 'Checkout unavailable',
            message: 'Open a published course from the online catalog.',
          ),
        ],
      );
    }
    return BlocProvider(
      create: (_) => CheckoutCubit(locator(), course.id),
      child: _CheckoutBody(course: course),
    );
  }
}

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.order});
  final RemoteOrder order;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        CheckoutCubit(locator(), order.courseId, initial: order)..refresh(),
    child: const _CheckoutBody(),
  );
}

class _CheckoutBody extends StatefulWidget {
  const _CheckoutBody({this.course});
  final LearningCourse? course;
  @override
  State<_CheckoutBody> createState() => _CheckoutBodyState();
}

class _CheckoutBodyState extends State<_CheckoutBody>
    with WidgetsBindingObserver {
  StreamSubscription<RealtimeEvent>? _subscription;
  bool _opening = false;
  bool _browserOpened = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (locator.isRegistered<RealtimeService>()) {
      _subscription = locator<RealtimeService>().events.listen((event) {
        if (mounted && event.type == 'order.updated') {
          unawaited(context.read<CheckoutCubit>().refresh());
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(context.read<CheckoutCubit>().refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    setState(() => _opening = true);
    final opened = await PaymentBrowser.open(uri);
    if (!mounted) return;
    setState(() {
      _opening = false;
      _browserOpened = opened;
    });
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open payment page. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CheckoutCubit, CheckoutState>(
    builder: (context, state) {
      final cubit = context.read<CheckoutCubit>();
      final order = state.order;
      final course = widget.course;
      return StudentDetailPage(
        title: course == null ? 'Order details' : 'Checkout',
        showSample: false,
        bottom: order == null && course != null
            ? CustomButton(
                title: 'Create payment order',
                isLoading: state.busy,
                onPressed: state.busy ? null : cubit.begin,
              )
            : CustomButton(
                title: 'Check order status',
                isLoading: state.busy,
                onPressed: state.busy || _opening ? null : cubit.refresh,
              ),
        children: [
          if (order == null && course != null) ...[
            AppCard(
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: CourseCover(
                      subject: course.cover,
                      thumbnailUrl: course.thumbnailUrl,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Text(course.title, style: TextFontStyle.cardTitle),
                  ),
                ],
              ),
            ),
            AppCard(
              child: Row(
                children: [
                  const Expanded(child: Text('Course price')),
                  Text(course.priceLabel, style: TextFontStyle.headline),
                ],
              ),
            ),
            const StatusBanner(
              title: 'Secure checkout',
              message:
                  'Create an order, then review the server-confirmed amount before opening the payment page.',
            ),
          ],
          if (order != null) ...[
            OrderSummary(order: order),
            StatusBanner(
              title: order.status.label,
              tone: order.status.tone,
              message: switch (order.status) {
                OrderStatus.pending =>
                  'Payment is not confirmed. Return here after payment and check status. Do not make another payment while this order is pending.',
                OrderStatus.paid =>
                  'The server confirmed this payment. Return to your course to refresh enrollment.',
                OrderStatus.failed =>
                  'The server reports that payment failed. Return to the course if you want to try again.',
                OrderStatus.cancelled =>
                  'The server reports that this order was cancelled.',
              },
            ),
            if (order.status == OrderStatus.pending && state.paymentUri != null)
              CustomButton(
                title: _browserOpened
                    ? 'Reopen payment page'
                    : 'Open payment page',
                isLoading: _opening,
                onPressed: state.busy || _opening || state.error != null
                    ? null
                    : () => _open(state.paymentUri!),
              ),
            if (order.status == OrderStatus.pending && state.paymentUri == null)
              const StatusBanner(
                title: 'Existing order',
                message:
                    'A pending order already exists. Check its status; if it stays pending, contact support.',
              ),
          ],
          if (state.error != null)
            StatusBanner(title: state.error!, tone: StatusTone.error),
        ],
      );
    },
  );
}
