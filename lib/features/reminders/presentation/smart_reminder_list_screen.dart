import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../fees/domain/fee_entities.dart';
import '../../fees/presentation/fee_providers.dart';
import '../data/reminder_repository.dart';
import '../data/reminder_template_engine.dart';
import '../domain/reminder_entities.dart';
import 'reminder_providers.dart';

/// Smart reminder list: "Who should I remind today?"
/// Ranked by overdue days + amount, with anti-spam awareness.
class SmartReminderListScreen extends ConsumerStatefulWidget {
  const SmartReminderListScreen({super.key});

  @override
  ConsumerState<SmartReminderListScreen> createState() =>
      _SmartReminderListScreenState();
}

class _SmartReminderListScreenState
    extends ConsumerState<SmartReminderListScreen> {
  List<ReminderCandidate> _candidates = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCandidates();
  }

  Future<void> _loadCandidates() async {
    setState(() => _isLoading = true);

    final feeRepo = ref.read(feeRepositoryProvider);
    final reminderRepo = ref.read(reminderRepositoryProvider);

    // Get all unpaid/partial invoices
    final allInvoices = await feeRepo._db.select(feeRepo._db.invoices).get();
    final candidates = <ReminderCandidate>[];

    for (final inv in allInvoices) {
      if (inv.status == 'paid' || inv.status == 'voided' || inv.status == 'waived') {
        continue;
      }

      final now = DateTime.now();
      final overdueDays = now.difference(inv.dueDate).inDays;
      if (overdueDays <= 0) continue; // only overdue

      // Get student info
      final student = await feeRepo._db.select(feeRepo._db.students)
        ..where((s) => s.id.equals(inv.studentId));
      final studentRow = await student.getSingleOrNull();
      if (studentRow == null) continue;

      final guardianPhone = studentRow.guardianPhone ?? studentRow.studentPhone ?? '';
      if (guardianPhone.isEmpty) continue;

      final lastReminder = await reminderRepo.getLastReminderForInvoice(inv.id);
      final totalPaid = await feeRepo.getTotalPaidForInvoice(inv.id);
      final balance = inv.total - totalPaid;

      candidates.add(ReminderCandidate(
        studentId: inv.studentId,
        studentName: studentRow.name,
        guardianName: studentRow.guardianName ?? '',
        guardianPhone: guardianPhone,
        invoiceId: inv.id,
        periodMonth: inv.periodMonth,
        amount: balance,
        dueDate: inv.dueDate,
        overdueDays: overdueDays,
        lastRemindedAt: lastReminder?.sentAt,
      ));
    }

    // Sort by urgency
    candidates.sort((a, b) => b.urgencyScore.compareTo(a.urgencyScore));

    if (mounted) {
      setState(() {
        _candidates = candidates;
        _isLoading = false;
      });
    }
  }

  void _sendReminder(ReminderCandidate candidate) async {
    final tone = ref.read(selectedToneProvider);
    final language = ref.read(selectedLanguageProvider);
    final templateKey = '$language-${tone.name}';

    final body = ReminderTemplateEngine.defaults[templateKey] ??
        ReminderTemplateEngine.defaults['en-neutral']!;

    final context = ReminderContext(
      studentName: candidate.studentName,
      guardianName: candidate.guardianName,
      periodMonth: FeeEngine.formatPeriod(candidate.periodMonth),
      amount: candidate.amount,
      dueDate: candidate.dueDate,
      teacherName: 'Teacher', // TODO: load from profile
      instituteName: 'Tuition Mate', // TODO: load from profile
    );

    final message = ReminderTemplateEngine.fill(body, context);

    // Show confirmation dialog with preview
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send Reminder'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('To: ${candidate.guardianName} (${candidate.guardianPhone})',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(message),
              ),
              const SizedBox(height: 8),
              Text(candidate.lastRemindedLabel,
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.send),
            label: const Text('WhatsApp'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Open WhatsApp
    final phone = candidate.guardianPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final url = 'https://wa.me/$phone?text=${Uri.encodeComponent(message)}';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }

    // Log the reminder
    await ref.read(reminderRepositoryProvider).logReminder(
          studentId: candidate.studentId,
          invoiceId: candidate.invoiceId,
          channel: ReminderChannel.whatsapp,
          message: message,
        );

    _loadCandidates(); // refresh
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _candidates.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 64, color: AppColors.success),
                      const SizedBox(height: 16),
                      Text('All caught up!',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('No overdue payments to remind',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.mutedText)),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Tone selector
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          const Text('Tone:',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          ...ReminderTone.values.map((tone) {
                            final selected = ref.watch(selectedToneProvider) == tone;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                selected: selected,
                                label: Text(tone.name[0].toUpperCase() +
                                    tone.name.substring(1)),
                                onSelected: (_) =>
                                    ref.read(selectedToneProvider.notifier).state = tone,
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    // Language selector
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          const Text('Language:',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          ...['en', 'bn'].map((lang) {
                            final selected = ref.watch(selectedLanguageProvider) == lang;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                selected: selected,
                                label: Text(lang == 'en' ? 'English' : 'বাংলা'),
                                onSelected: (_) =>
                                    ref.read(selectedLanguageProvider.notifier).state = lang,
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Candidate list
                    Expanded(
                      child: ListView.builder(
                        itemCount: _candidates.length,
                        itemBuilder: (context, i) {
                          final candidate = _candidates[i];
                          return _ReminderCard(
                            candidate: candidate,
                            onSend: () => _sendReminder(candidate),
                          );
                        },
                      ),
                    ),
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: bulk reminder flow
        },
        label: const Text('Bulk Remind'),
        icon: const Icon(Icons.groups),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.candidate, required this.onSend});

  final ReminderCandidate candidate;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _urgencyColor(candidate.overdueDays),
          child: Text(
            '${candidate.overdueDays}d',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        title: Text(
          candidate.studentName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('৳${candidate.amount.toStringAsFixed(0)} overdue'),
            Text(
              candidate.lastRemindedLabel,
              style: TextStyle(
                color: candidate.lastRemindedAt != null
                    ? AppColors.warning
                    : AppColors.mutedText,
                fontSize: 11,
              ),
            ),
          ],
        ),
        trailing: ElevatedButton.icon(
          onPressed: onSend,
          icon: const Icon(Icons.send, size: 16),
          label: const Text('Remind'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
        ),
      ),
    );
  }

  Color _urgencyColor(int days) {
    if (days > 30) return AppColors.danger;
    if (days > 14) return AppColors.warning;
    return AppColors.primary;
  }
}
