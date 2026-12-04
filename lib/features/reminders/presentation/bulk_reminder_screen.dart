import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../fees/domain/fee_engine.dart';
import '../data/reminder_repository.dart';
import '../data/reminder_template_engine.dart';
import '../domain/reminder_entities.dart';
import 'reminder_providers.dart';

/// Bulk reminder flow: step through students one by one.
class BulkReminderScreen extends ConsumerStatefulWidget {
  const BulkReminderScreen({super.key, required this.candidates});

  final List<ReminderCandidate> candidates;

  @override
  ConsumerState<BulkReminderScreen> createState() => _BulkReminderScreenState();
}

class _BulkReminderScreenState extends ConsumerState<BulkReminderScreen> {
  int _currentIndex = 0;
  final Set<String> _sentIds = {};
  final Set<String> _skippedIds = {};

  ReminderCandidate? get _current =>
      _currentIndex < widget.candidates.length
          ? widget.candidates[_currentIndex]
          : null;

  void _next() {
    if (_currentIndex < widget.candidates.length - 1) {
      setState(() => _currentIndex++);
    } else {
      _finish();
    }
  }

  void _skip() {
    if (_current != null) {
      _skippedIds.add(_current!.studentId);
    }
    _next();
  }

  void _finish() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Done! Sent ${_sentIds.length}, skipped ${_skippedIds.length}'),
      ),
    );
  }

  Future<void> _send() async {
    final candidate = _current;
    if (candidate == null) return;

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
      teacherName: 'Teacher',
      instituteName: 'Tuition Mate',
    );

    final message = ReminderTemplateEngine.fill(body, context);

    // Open WhatsApp
    final phone = candidate.guardianPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final url = 'https://wa.me/$phone?text=${Uri.encodeComponent(message)}';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }

    // Log
    await ref.read(reminderRepositoryProvider).logReminder(
          studentId: candidate.studentId,
          invoiceId: candidate.invoiceId,
          channel: ReminderChannel.whatsapp,
          message: message,
        );

    _sentIds.add(candidate.studentId);
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final candidate = _current;

    if (candidate == null) {
      return Scaffold(
        body: Center(child: Text('All done!')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${_currentIndex + 1} / ${widget.candidates.length}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress indicator
            LinearProgressIndicator(
              value: (_currentIndex + 1) / widget.candidates.length,
            ),
            const SizedBox(height: 24),

            // Student card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      candidate.studentName,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Guardian: ${candidate.guardianName}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      'Phone: ${candidate.guardianPhone}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '৳${candidate.amount.toStringAsFixed(0)} overdue by ${candidate.overdueDays} days',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      candidate.lastRemindedLabel,
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Message preview
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Message Preview',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(_buildPreview(candidate)),
                ],
              ),
            ),

            const Spacer(),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _skip,
                    child: const Text('Skip'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                    label: const Text('Send WhatsApp'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _buildPreview(ReminderCandidate candidate) {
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
      teacherName: 'Teacher',
      instituteName: 'Tuition Mate',
    );
    return ReminderTemplateEngine.fill(body, context);
  }
}
