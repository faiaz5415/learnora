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
    (
      'Cannot sign in',
      'Check your email, password and internet connection. If a request times out, wait and try again.',
    ),
    (
      'Session not verified',
      'If you see a cached-session warning, use Check again when your internet improves. Account permissions and online learning access require verification.',
    ),
    (
      'An assessment was interrupted',
      'For a real timed quiz, reconnect and check the current attempt before submitting. Practice answers are currently held only on the open page.',
    ),
    (
      'My storage is full',
      'Check available device storage. Download management is not connected yet; no sample download occupies storage.',
    ),
    (
      'A lesson will not open',
      'For a real course, verify enrollment, connection and available media. Downloaded sample cards are not actual media files.',
    ),
    (
      'My discussion reply did not send',
      'Keep the draft open while reconnecting. Sending and message recovery will be enabled with the backend.',
    ),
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
