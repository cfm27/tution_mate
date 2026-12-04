import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

/// Help screen - quick guide, FAQ, contact support.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Quick start guide
          _SectionHeader(title: 'Quick Start Guide'),
          const SizedBox(height: 12),
          _GuideCard(
            title: '1. Set Up Your Profile',
            description: 'Add your name, institute name, phone, and logo. This appears on receipts.',
            icon: Icons.person,
            onTap: () => context.push('/settings/profile'),
          ),
          _GuideCard(
            title: '2. Create Batches',
            description: 'Add batches with subject, schedule, and default monthly fee.',
            icon: Icons.groups,
            onTap: () => context.go('/batches/new'),
          ),
          _GuideCard(
            title: '3. Add Students',
            description: 'Add students with guardian contacts, assign to batches, set fee overrides.',
            icon: Icons.person_add,
            onTap: () => context.go('/students/new'),
          ),
          _GuideCard(
            title: '4. Take Attendance',
            description: 'Select a batch and date, tap P/A/L/E for each student. Auto-saves.',
            icon: Icons.check_circle,
            onTap: () => context.go('/attendance'),
          ),
          _GuideCard(
            title: '5. Track Fees',
            description: 'View monthly collection, overdue students, record payments with one tap.',
            icon: Icons.payment,
            onTap: () => context.go('/fees'),
          ),
          _GuideCard(
            title: '6. Send Reminders',
            description: 'Smart reminder list ranks overdue students. Tap to send WhatsApp/SMS.',
            icon: Icons.notifications,
            onTap: () => context.go('/reminders'),
          ),
          _GuideCard(
            title: '7. View Reports',
            description: 'Monthly collection, outstanding dues, batch income, profit & loss.',
            icon: Icons.analytics,
            onTap: () => context.go('/reports'),
          ),

          const SizedBox(height: 24),

          // FAQ
          _SectionHeader(title: 'Frequently Asked Questions'),
          const SizedBox(height: 12),
          _FAQItem(
            question: 'How do I change the currency?',
            answer: 'Go to Settings → General → Currency. Supports BDT, USD, INR, PKR.',
          ),
          _FAQItem(
            question: 'Can I use the app in Bengali?',
            answer: 'Yes! Settings → General → Language → বাংলা. All text translates.',
          ),
          _FAQItem(
            question: 'How does the PIN lock work?',
            answer: 'Set a 4-digit PIN in Settings → Security. App locks after 1 minute in background (configurable). Enable biometric for faster unlock.',
          ),
          _FAQItem(
            question: 'I forgot my PIN. What do I do?',
            answer: 'You must uninstall and reinstall the app. This deletes ALL local data. Enable biometric unlock to avoid this.',
          ),
          _FAQItem(
            question: 'How do I backup my data?',
            answer: 'Settings → Backup & Restore → Create Backup Now. Enter a password to encrypt. Save the .tmbak file to cloud or share it.',
          ),
          _FAQItem(
            question: 'How do I restore from a backup?',
            answer: 'Settings → Backup & Restore → tap a backup file → enter password → confirm restore. App restarts with restored data.',
          ),
          _FAQItem(
            question: 'Can I import students from Excel/CSV?',
            answer: 'Yes! Settings → Import/Export → Import Students (CSV). Use the format shown in the reference section.',
          ),
          _FAQItem(
            question: 'How do late fees work?',
            answer: 'Settings → Receipts → Late Fee Rules. Choose flat amount or per-day after a grace period. Applied automatically to overdue invoices.',
          ),
          _FAQItem(
            question: 'What\'s the difference between Monthly Fixed and Per-Class billing?',
            answer: 'Monthly Fixed charges the same amount every month. Per-Class charges based on classes attended (Present + Late), with a minimum.',
          ),
          _FAQItem(
            question: 'How do I customize receipts?',
            answer: 'Settings → Receipts. Add logo, footer note, signature image. These appear on all PDF receipts.',
          ),
          _FAQItem(
            question: 'Can I use the app offline?',
            answer: 'Yes! Tuition Mate is 100% offline-first. All data lives on your device. No internet required for core features.',
          ),
          _FAQItem(
            question: 'How do I export reports?',
            answer: 'Go to Reports (More → Reports), select a report type and date range, then tap Export CSV or Export PDF. Share via any app.',
          ),
          _FAQItem(
            question: 'Is my data private?',
            answer: '100% yes. All data stays on your device. No analytics, no tracking, no cloud unless you enable it. Read the Privacy screen for details.',
          ),

          const SizedBox(height: 24),

          // Contact support
          _SectionHeader(title: 'Contact Support'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.headset_mic, size: 48, color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(
                    'Need More Help?',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'We\'re here to help. Email us with your question and we\'ll get back to you.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _launchEmail('support@tuitionmate.app'),
                          icon: const Icon(Icons.email),
                          label: const Text('Email Support'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _launchWeb('https://tuitionmate.app/help'),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Online Help'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'support@tuitionmate.app',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _launchEmail(String email) async {
    final url = 'mailto:$email?subject=Tuition Mate Support';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  Future<void> _launchWeb(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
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

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _FAQItem extends StatelessWidget {
  const _FAQItem({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(question, style: const TextStyle(fontWeight: FontWeight.w600)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(answer, style: TextStyle(color: AppColors.mutedText, height: 1.5)),
          ),
        ],
      ),
    );
  }
}
