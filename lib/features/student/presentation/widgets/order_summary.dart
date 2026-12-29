import 'package:flutter/material.dart';

import '../../../../common_widgets/app_card.dart';
import '../../../../common_widgets/status_banner.dart';
import '../../../../common_widgets/status_chip.dart';
import '../../../../constants/app_sizes.dart';
import '../../../../constants/text_font_style.dart';
import '../../model/commerce.dart';

extension OrderStatusUi on OrderStatus {
  String get label => switch (this) {
    OrderStatus.pending => 'Pending',
    OrderStatus.paid => 'Paid',
    OrderStatus.failed => 'Failed',
    OrderStatus.cancelled => 'Cancelled',
  };
  StatusTone get tone => switch (this) {
    OrderStatus.pending => StatusTone.warning,
    OrderStatus.paid => StatusTone.success,
    OrderStatus.failed => StatusTone.error,
    OrderStatus.cancelled => StatusTone.info,
  };
}

class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.order, this.onTap});
  final RemoteOrder order;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(order.courseTitle, style: TextFontStyle.cardTitle),
        const SizedBox(height: AppSizes.sm),
        Text(order.amountLabel, style: TextFontStyle.headline),
        const SizedBox(height: AppSizes.sm),
        StatusChip(label: order.status.label, tone: order.status.tone),
        const Divider(),
        Text('Reference: ${order.id}', style: TextFontStyle.caption),
        Text(
          'Date: ${MaterialLocalizations.of(context).formatMediumDate(order.createdAt.toLocal())}',
          style: TextFontStyle.caption,
        ),
        if (order.provider == 'mock') const Text('Test payment provider'),
      ],
    ),
  );
}
