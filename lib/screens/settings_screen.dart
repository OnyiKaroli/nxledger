import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/settings_provider.dart';
import '../services/export_service.dart';
import '../services/notification_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    void showComingSoon(String feature) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$feature feature coming soon', style: GoogleFonts.outfit()),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }

    void showCurrencyDialog() {
      final currencies = [
        {'symbol': 'KSh', 'name': 'Kenyan Shilling'},
        {'symbol': '\$', 'name': 'US Dollar'},
        {'symbol': '€', 'name': 'Euro'},
        {'symbol': '£', 'name': 'British Pound'},
        {'symbol': 'UGX', 'name': 'Ugandan Shilling'},
        {'symbol': 'TZS', 'name': 'Tanzanian Shilling'},
      ];

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Select Currency', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: currencies.length,
              itemBuilder: (context, index) {
                final c = currencies[index];
                final isSelected = settings.currency == c['symbol'];
                return ListTile(
                  title: Text(c['name']!, style: GoogleFonts.outfit()),
                  trailing: isSelected ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary) : null,
                  onTap: () {
                    settingsNotifier.setCurrency(c['symbol']!, c['name']!);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildSection(context, 'Preferences', [
            _SettingsTile(
              icon: Icons.dark_mode_rounded,
              title: 'Dark Mode',
              color: Colors.indigo,
              trailing: Switch(
                value: settings.isDarkMode,
                onChanged: (v) => settingsNotifier.toggleDarkMode(v),
                activeColor: Theme.of(context).colorScheme.primary,
              ),
            ),
            _SettingsTile(
              icon: Icons.currency_exchange_rounded,
              title: 'Currency',
              color: Colors.green,
              trailing: Text(
                '${settings.currency} (${settings.currencyName})',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.grey[600]),
              ),
              onTap: showCurrencyDialog,
            ),
          ]),
          const SizedBox(height: 32),
          _buildSection(context, 'Account & Backup', [
            _SettingsTile(
              icon: Icons.cloud_sync_rounded,
              title: 'Cloud Sync',
              subtitle: 'Backup your data to the cloud',
              color: Colors.blue,
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'BETA',
                  style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue),
                ),
              ),
              onTap: () => showComingSoon('Cloud Sync'),
            ),
            _SettingsTile(
              icon: Icons.account_circle_rounded,
              title: 'User Account',
              subtitle: 'Sign in to sync devices',
              color: Colors.orange,
              onTap: () => showComingSoon('Account Management'),
            ),
            _SettingsTile(
              icon: Icons.download_rounded,
              title: 'Export Data',
              subtitle: 'Save your ledger to CSV',
              color: Colors.purple,
              onTap: () async {
                try {
                  await ExportService.exportToCSV();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Export failed: $e')),
                  );
                }
              },
            ),
            _SettingsTile(
              icon: Icons.notification_important_rounded,
              title: 'Test Notification',
              subtitle: 'Send a test reminder',
              color: Colors.blue,
              onTap: () async {
                await NotificationService.showNotification(
                  id: 999,
                  title: 'Nx Ledger Test',
                  body: 'This is a test notification from Nx Ledger!',
                );
              },
            ),
          ]),
          const SizedBox(height: 32),
          _buildSection(context, 'About', [
            _SettingsTile(
              icon: Icons.help_outline_rounded,
              title: 'Help & FAQ',
              color: Colors.teal,
              onTap: () => showComingSoon('Help & FAQ'),
            ),
            _SettingsTile(
              icon: Icons.info_outline_rounded,
              title: 'Nx Ledger Information',
              color: Colors.grey,
              trailing: Text(
                'v1.2.0',
                style: GoogleFonts.outfit(color: Colors.grey),
              ),
              onTap: () => showComingSoon('Version Info'),
            ),
          ]),
          const SizedBox(height: 48),
          Center(
            child: Text(
              'Made with love for Finance',
              style: GoogleFonts.outfit(
                color: Colors.grey[400],
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 12),
          child: Text(
            title.toUpperCase(),
            style: GoogleFonts.outfit(
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.white.withOpacity(0.05) 
                  : Colors.black.withOpacity(0.05),
            ),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.color,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey[600]),
            )
          : null,
      trailing: trailing ?? Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
    );
  }
}
