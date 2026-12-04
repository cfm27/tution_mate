import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../onboarding/l10n/app_localizations.dart';
import '../data/settings_repository.dart';
import '../domain/settings_entities.dart'
    show TeacherProfile, AppSettings, LateFeeConfig, ReceiptCustomization, NotificationTimes, AppLockSettings, BackupInfo;
import 'settings_providers.dart';
import 'profile_screen.dart';
import 'general_settings_screen.dart';
import 'receipt_settings_screen.dart';
import 'security_settings_screen.dart';
import 'backup_settings_screen.dart';
import 'import_export_screen.dart';
import 'privacy_screen.dart';
import 'help_screen.dart';

/// Settings screen - main entry point with sections.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(teacherProfileProvider);
    final settingsAsync = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: profileAsync.when(
        data: (profile) => settingsAsync.when(
          data: (settings) => _SettingsContent(profile: profile, settings: settings),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({required this.profile, required this.settings});

  final TeacherProfile profile;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Profile section
        _SectionCard(
          title: 'Profile',
          subtitle: 'Your information and preferences',
          leading: Icon(Icons.person, color: AppColors.primary),
          onTap: () => context.push('/settings/profile'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // General settings
        _SectionCard(
          title: 'General',
          subtitle: 'Language, currency, theme, billing defaults',
          leading: Icon(Icons.settings, color: AppColors.primary),
          onTap: () => context.push('/settings/general'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Receipt settings
        _SectionCard(
          title: 'Receipts',
          subtitle: 'Logo, footer, signature, late fee rules',
          leading: Icon(Icons.receipt_long, color: AppColors.primary),
          onTap: () => context.push('/settings/receipts'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Security
        _SectionCard(
          title: 'Security',
          subtitle: 'PIN, biometric, app lock timeout',
          leading: Icon(Icons.security, color: AppColors.primary),
          onTap: () => context.push('/settings/security'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Notifications
        _SectionCard(
          title: 'Notifications',
          subtitle: 'Daily summary, month-start, due tomorrow',
          leading: Icon(Icons.notifications, color: AppColors.primary),
          onTap: () => context.push('/settings/notifications'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Backup & Restore
        _SectionCard(
          title: 'Backup & Restore',
          subtitle: 'Encrypted backups, auto backup, restore',
          leading: Icon(Icons.backup, color: AppColors.primary),
          onTap: () => context.push('/settings/backup'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Import/Export
        _SectionCard(
          title: 'Import / Export',
          subtitle: 'Students CSV, payments CSV',
          leading: Icon(Icons.import_export, color: AppColors.primary),
          onTap: () => context.push('/settings/import-export'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Payment Gateways
        _SectionCard(
          title: 'Payment Gateways',
          subtitle: 'bKash, Nagad, Bank transfer setup',
          leading: Icon(Icons.payment, color: AppColors.primary),
          onTap: () => context.push('/settings/payment-gateways'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Cloud Sync
        _SectionCard(
          title: 'Cloud Sync',
          subtitle: 'Supabase backup, guardian portal, sync status',
          leading: Icon(Icons.cloud_sync, color: AppColors.primary),
          onTap: () => context.push('/cloud/sync'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Privacy
        _SectionCard(
          title: 'Privacy',
          subtitle: 'Data storage, cloud sync, privacy policy',
          leading: Icon(Icons.privacy_tip, color: AppColors.primary),
          onTap: () => context.push('/settings/privacy'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 12),

        // Help
        _SectionCard(
          title: 'Help & Support',
          subtitle: 'Quick guide, FAQ, contact support',
          leading: Icon(Icons.help, color: AppColors.primary),
          onTap: () => context.push('/settings/help'),
          trailing: const Icon(Icons.chevron_right),
        ),

        const SizedBox(height: 24),

        // Version info
        Center(
          child: Column(
            children: [
              Text(
                'Tuition Mate v1.0.0',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedText,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Offline-first tuition management',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedText,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

/// Reusable section card.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.onTap,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget leading;
  final VoidCallback onTap;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          child: leading,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
