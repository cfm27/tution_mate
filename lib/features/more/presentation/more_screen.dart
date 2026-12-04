import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle(title: 'Reminders'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_active, color: AppColors.primary),
                  title: const Text('Smart Reminder List'),
                  subtitle: const Text('Who should I remind today?'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/reminders'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.template, color: AppColors.primary),
                  title: const Text('Reminder Templates'),
                  subtitle: const Text('Edit WhatsApp/SMS message templates'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/reminders/templates/new'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _SectionTitle(title: 'Settings'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.settings, color: AppColors.primary),
                  title: const Text('All Settings'),
                  subtitle: const Text('Profile, general, receipts, security, notifications, backup'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock, color: AppColors.primary),
                  title: const Text('Security & PIN'),
                  subtitle: const Text('Change PIN, biometric, lock timeout'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/security'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.currency_rupee, color: AppColors.primary),
                  title: const Text('Currency & Language'),
                  subtitle: const Text('BDT/USD/INR, English/বাংলা'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/general'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.receipt_long, color: AppColors.primary),
                  title: const Text('Receipt Customization'),
                  subtitle: const Text('Logo, footer, signature, late fees'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/receipts'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications, color: AppColors.primary),
                  title: const Text('Notifications'),
                  subtitle: const Text('Daily summary, month-start, due tomorrow'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/notifications'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.backup, color: AppColors.primary),
                  title: const Text('Backup & Restore'),
                  subtitle: const Text('Encrypted backups, auto backup, restore'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/backup'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.payment, color: AppColors.primary),
                  title: const Text('Payment Gateways'),
                  subtitle: const Text('bKash, Nagad, Bank transfer setup'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/payment-gateways'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_sync, color: AppColors.primary),
                  title: const Text('Cloud Sync'),
                  subtitle: const Text('Supabase backup, guardian portal, sync status'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/cloud/sync'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip, color: AppColors.primary),
                  title: const Text('Privacy'),
                  subtitle: const Text('Data storage, cloud sync, privacy policy'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.help, color: AppColors.primary),
                  title: const Text('Help & Support'),
                  subtitle: const Text('Quick guide, FAQ, contact support'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/settings/help'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _SectionTitle(title: 'Data'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.analytics, color: AppColors.primary),
                  title: const Text('Reports Center'),
                  subtitle: const Text('Monthly, batch, dues, payments, profit'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/reports'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download, color: AppColors.primary),
                  title: const Text('Export Data'),
                  subtitle: const Text('CSV backup of students, fees, attendance'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_upload, color: AppColors.primary),
                  title: const Text('Cloud Sync'),
                  subtitle: const Text('Supabase / Firebase backup'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _SectionTitle(title: 'About'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info, color: AppColors.primary),
                  title: const Text('Version 1.0.0'),
                  subtitle: const Text('Tuition Mate - Offline-first tuition management'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.bug_report, color: AppColors.primary),
                  title: const Text('Report a Bug'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedText,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
