import 'package:flutter/material.dart';

import '../../../common_widgets/app_card.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  static const _topics = [
    (
      'I am offline',
      'Previously saved content can be used offline once downloads are connected. Connect again to refresh your learning data.',
    ),
    (
      'A download failed',
      'Check available storage and your connection. Download retry will resume when the download engine is connected.',
    ),
    (
      'Progress not synced',
      'Once local sync is connected, pending changes will be sent when the network is available.',
    ),
    (
      'Payment is pending',
      'Do not start another payment until the order status has been checked.',
    ),
    ('Cannot sign in', 'Check your email, password and internet connection.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Help and recovery')),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        Text('How can we help?', style: TextFontStyle.headline),
        const SizedBox(height: AppSizes.lg),
        for (final topic in _topics) ...[
          AppCard(
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              title: Text(topic.$1, style: TextFontStyle.bodyStrong),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(topic.$2, style: TextFontStyle.body)],
            ),
          ),
          const SizedBox(height: AppSizes.sm),
        ],
      ],
    ),
  );
}
