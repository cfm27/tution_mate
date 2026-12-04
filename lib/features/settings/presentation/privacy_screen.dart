import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

/// Privacy screen - data safety, cloud sync, privacy policy.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & Data Safety')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Data storage
          _SectionHeader(title: 'Where Your Data Lives'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.phone_android, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '100% Offline-First',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'All your data — students, fees, attendance, payments, reminders, settings — '
                  'is stored locally on your device in an encrypted SQLite database. '
                  'Nothing leaves your phone unless you explicitly choose to share or back it up.',
                  style: TextStyle(height: 1.5),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.lock, color: AppColors.success),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Encrypted at rest',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'The database is encrypted. Backups are encrypted with your password. '
                  'Your PIN is stored securely using platform-secure storage.',
                  style: TextStyle(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Cloud backup
          _SectionHeader(title: 'Cloud Backup (Optional)'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.cloud, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You Are In Control',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Cloud backup is completely optional and disabled by default. '
                  'If you enable it, your encrypted backup file will be uploaded to your chosen cloud provider '
                  '(Google Drive, iCloud, etc.). You can disable it at any time, and all cloud data will be deleted.',
                  style: TextStyle(height: 1.5),
                ),
                const SizedBox(height: 16),
                const Text(
                  'We never have access to your data. The encryption key never leaves your device.',
                  style: TextStyle(height: 1.5, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Data collected
          _SectionHeader(title: 'What Data We Collect'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The app only stores data you explicitly enter:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  _DataItem(icon: Icons.person, title: 'Student Information', description: 'Names, photos, guardian contacts, school, class, fee overrides'),
                  _DataItem(icon: Icons.payment, title: 'Financial Records', description: 'Invoices, payments, discounts, late fees, receipts'),
                  _DataItem(icon: Icons.check_circle, title: 'Attendance', description: 'Daily attendance status per student per batch'),
                  _DataItem(icon: Icons.settings, title: 'App Preferences', description: 'Theme, language, currency, billing defaults, late fee rules'),
                  _DataItem(icon: Icons.notifications, title: 'Reminder Logs', description: 'When and how reminders were sent'),
                  _DataItem(icon: Icons.security, title: 'Security Settings', description: 'PIN hash, biometric preferences, lock timeout'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Data not collected
          _SectionHeader(title: 'What We DON\'T Collect'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _NoDataItem('No analytics or usage tracking'),
                  _NoDataItem('No advertising IDs or device fingerprints'),
                  _NoDataItem('No location data'),
                  _NoDataItem('No microphone or camera access (except for profile/photo)'),
                  _NoDataItem('No contacts access (except for manual entry)'),
                  _NoDataItem('No network requests unless you share/backup'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Your rights
          _SectionHeader(title: 'Your Rights'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'You have full control over your data:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  _RightItem('Export all data as encrypted backup or CSV at any time'),
                  _RightItem('Delete all data by uninstalling the app (or use in-app reset)'),
                  _RightItem('Disable cloud backup and delete cloud data anytime'),
                  _RightItem('Change PIN, biometric, and lock settings anytime'),
                  _RightItem('View and edit all student/fee/attendance records'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Privacy policy
          _SectionHeader(title: 'Privacy Policy'),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.policy, color: AppColors.primary),
              title: const Text('Read Full Privacy Policy'),
              subtitle: const Text('Detailed legal document'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // Open privacy policy (could be a local HTML file or web link)
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Privacy Policy'),
                    content: SingleChildScrollView(
                      child: Text(_privacyPolicyText),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Contact
          Center(
            child: Text(
              'Questions? Contact: support@tuitionmate.app',
              style: TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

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

class _DataItem extends StatelessWidget {
  const _DataItem({required this.icon, required this.title, required this.description});

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(description, style: TextStyle(color: AppColors.mutedText, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoDataItem extends StatelessWidget {
  const _NoDataItem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: AppColors.success, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _RightItem extends StatelessWidget {
  const _RightItem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check, color: AppColors.success, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

const String _privacyPolicyText = '''
TUITION MATE PRIVACY POLICY

Last updated: 2024

1. INFORMATION WE COLLECT
Tuition Mate is an offline-first application. All data you enter is stored locally on your device. We do not collect, transmit, or store any personal information on our servers.

Data stored locally includes:
• Student information (names, photos, guardian contacts, school, class)
• Financial records (invoices, payments, discounts, receipts)
• Attendance records
• App preferences and settings
• Reminder logs
• Security settings (PIN hash, biometric preferences)

2. HOW YOUR DATA IS USED
Your data is used solely for the functioning of the app:
• Managing students and batches
• Tracking fees and payments
• Recording attendance
• Sending reminders (via WhatsApp/SMS you initiate)
• Generating reports and receipts

3. DATA SHARING
We do not share your data with any third parties. 
You may choose to share data via:
• WhatsApp/SMS reminders (you initiate each message)
• Exporting CSV/PDF reports (you choose where to send)
• Encrypted backups (you choose where to store/share)

4. DATA SECURITY
• Local database is encrypted
• Backups are encrypted with your password
• PIN stored in platform-secure storage
• Biometric data never leaves your device

5. YOUR RIGHTS
• Export all data anytime (backup, CSV, PDF)
• Delete all data by uninstalling the app
• Disable cloud backup anytime
• Full control over all records

6. CHILDREN'S PRIVACY
The app is not directed at children under 13. 
Student data is entered by the teacher/guardian.

7. CHANGES TO THIS POLICY
We may update this policy. Continued use constitutes acceptance.

8. CONTACT
Questions: support@tuitionmate.app

By using Tuition Mate, you agree to this policy.
''';
