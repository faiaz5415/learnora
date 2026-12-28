import 'package:flutter/material.dart';
import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../auth/model/auth_session.dart';
import 'profile_screen.dart';
import 'help_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.user});
  final AuthUser user;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      children: [
        Text('Learning preferences', style: TextFontStyle.sectionTitle),
        const SizedBox(height: AppSizes.md),
        const AppCard(
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Download over Wi-Fi only'),
                subtitle: Text('Available with offline downloads'),
                value: false,
                onChanged: null,
              ),
              Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Data saver'),
                subtitle: Text('Available with media playback'),
                value: false,
                onChanged: null,
              ),
              Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Push notifications'),
                subtitle: Text(
                  'Available when device registration is configured',
                ),
                value: false,
                onChanged: null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        Text('Account and security', style: TextFontStyle.sectionTitle),
        const SizedBox(height: AppSizes.md),
        AppCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: const Text('Profile information'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => ProfileScreen(user: user)),
                ),
              ),
              const Divider(),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.password_outlined),
                title: Text('Change password'),
                subtitle: Text('Not connected'),
                enabled: false,
              ),
              const Divider(),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.devices_outlined),
                title: Text('Manage signed-in devices'),
                subtitle: Text('Not connected'),
                enabled: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        const StatusBanner(
          title: 'Preferences not connected',
          message:
              'Controls are disabled until the corresponding storage, media or account service is available.',
        ),
        const SizedBox(height: AppSizes.md),
        AppCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.help_outline),
            title: const Text('Help and recovery'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push<void>(MaterialPageRoute(builder: (_) => const HelpScreen())),
          ),
        ),
      ],
    ),
  );
}
