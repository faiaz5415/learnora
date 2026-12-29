import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/status_banner.dart';
import '../../../helpers/di.dart';
import '../bloc/activity_list_cubit.dart';
import '../model/commerce.dart';
import '../repository/commerce_repository.dart';
import 'checkout_screen.dart';
import 'widgets/activity_list_body.dart';
import 'widgets/order_summary.dart';
import 'widgets/student_detail_page.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<CommerceRepository>()) {
      return const StudentDetailPage(
        title: 'Payment history',
        showSample: false,
        children: [StatusBanner(title: 'Payment history unavailable')],
      );
    }
    return BlocProvider(
      create: (_) =>
          ActivityListCubit<RemoteOrder>(locator<CommerceRepository>().orders)
            ..load(),
      child: ActivityListBody<RemoteOrder>(
        title: 'Payment history',
        emptyMessage:
            'Your orders will appear here once you purchase a course.',
        icon: Icons.receipt_long_outlined,
        itemBuilder: (context, order, busy) => OrderSummary(
          order: order,
          onTap: busy
              ? null
              : () async {
                  final cubit = context.read<ActivityListCubit<RemoteOrder>>();
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => OrderDetailScreen(order: order),
                    ),
                  );
                  if (!cubit.isClosed) await cubit.load();
                },
        ),
      ),
    );
  }
}
