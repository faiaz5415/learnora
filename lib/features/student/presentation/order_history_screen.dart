import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../common_widgets/reliability_banner.dart';
import '../../../common_widgets/status_chip.dart';
import '../../../common_widgets/state_view.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../data/student_activity_samples.dart';
import '../model/student_activity.dart';
import 'widgets/filter_chips.dart';
import 'widgets/student_detail_page.dart';

class _OrderFilterCubit extends Cubit<String> {
  _OrderFilterCubit() : super('All');
  void select(String value) => emit(value);
}

extension _OrderStatusUi on SampleOrderStatus {
  String get label => switch (this) {
    SampleOrderStatus.paid => 'Paid',
    SampleOrderStatus.pending => 'Pending',
    SampleOrderStatus.failed => 'Failed',
    SampleOrderStatus.cancelled => 'Cancelled',
  };
  StatusTone get tone => switch (this) {
    SampleOrderStatus.paid => StatusTone.success,
    SampleOrderStatus.pending => StatusTone.warning,
    SampleOrderStatus.failed => StatusTone.error,
    SampleOrderStatus.cancelled => StatusTone.info,
  };
}

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => _OrderFilterCubit(),
    child: BlocBuilder<_OrderFilterCubit, String>(
      builder: (context, filter) {
        final orders = StudentActivitySamples.orders
            .where((order) => filter == 'All' || order.status.label == filter)
            .toList();
        return StudentDetailPage(
          title: 'Payment history',
          children: [
            const StatusBanner(
              title: 'Sample transactions',
              message:
                  'Only the payment server can confirm a purchase or grant course access.',
            ),
            FilterChips(
              items: [
                'All',
                ...SampleOrderStatus.values.map((status) => status.label),
              ],
              selected: filter,
              onSelected: context.read<_OrderFilterCubit>().select,
            ),
            if (orders.isEmpty)
              const StateView(
                title: 'No matching orders',
                message: 'Select another payment status.',
                icon: Icons.receipt_long_outlined,
              ),
            for (final order in orders)
              AppCard(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => _OrderDetail(order: order)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.course,
                            style: TextFontStyle.cardTitle,
                          ),
                        ),
                        Text(
                          'BDT ${order.amount}',
                          style: TextFontStyle.bodyStrong,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      '${order.id} | ${order.date}',
                      style: TextFontStyle.caption,
                    ),
                    const SizedBox(height: AppSizes.md),
                    StatusChip(
                      label: order.status.label,
                      tone: order.status.tone,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _OrderDetail extends StatelessWidget {
  const _OrderDetail({required this.order});
  final LearningOrder order;
  @override
  Widget build(BuildContext context) => StudentDetailPage(
    title: 'Order details',
    children: [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(order.course, style: TextFontStyle.headline),
            const SizedBox(height: AppSizes.md),
            Text('BDT ${order.amount}', style: TextFontStyle.display),
            const SizedBox(height: AppSizes.md),
            StatusChip(label: order.status.label, tone: order.status.tone),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Order reference'),
              subtitle: Text(order.id),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(order.date),
            ),
          ],
        ),
      ),
      if (order.status == SampleOrderStatus.pending)
        const ReliabilityBanner(
          state: ReliabilityState.paymentPending,
          message:
              'This is an example pending order. For a real transaction, check order status before starting another payment.',
        )
      else
        StatusBanner(
          title: switch (order.status) {
            SampleOrderStatus.paid => 'Sample payment confirmed',
            SampleOrderStatus.pending => 'Awaiting confirmation',
            SampleOrderStatus.failed => 'Sample payment failed',
            SampleOrderStatus.cancelled => 'Sample payment cancelled',
          },
          tone: order.status.tone,
          message:
              'This is a UI fixture, not a real transaction. Payments and status recovery will be connected to the orders API.',
        ),
    ],
  );
}
