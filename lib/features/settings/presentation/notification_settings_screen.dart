import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/settings_repository.dart';
import '../domain/settings_entities.dart'
    show NotificationTimes;
import 'settings_providers.dart';

/// Notification settings screen.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  int _dailySummaryHour = 9;
  int _dailySummaryMinute = 0;
  int _monthStartDay = 1;
  int _monthStartHour = 9;
  int _monthStartMinute = 0;
  bool _dueTomorrowEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final times = await ref.read(settingsRepositoryProvider).getNotificationTimes();
    if (mounted) {
      setState(() {
        _dailySummaryHour = times.dailySummaryHour;
        _dailySummaryMinute = times.dailySummaryMinute;
        _monthStartDay = times.monthStartDay;
        _monthStartHour = times.monthStartHour;
        _monthStartMinute = times.monthStartMinute;
        _dueTomorrowEnabled = times.dueTomorrowEnabled;
      });
    }
  }

  Future<void> _save() async {
    await ref.read(settingsRepositoryProvider).updateNotificationTimes(NotificationTimes(
      dailySummaryHour: _dailySummaryHour,
      dailySummaryMinute: _dailySummaryMinute,
      monthStartDay: _monthStartDay,
      monthStartHour: _monthStartHour,
      monthStartMinute: _monthStartMinute,
      dueTomorrowEnabled: _dueTomorrowEnabled,
    ));
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification settings saved'), backgroundColor: AppColors.success),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Daily summary
          _SectionHeader(title: 'Daily Summary'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Enabled'),
                  subtitle: const Text('Receive daily collection summary'),
                  value: true, // Always enabled for now
                  onChanged: null,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.access_time, color: AppColors.primary),
                  title: const Text('Time'),
                  subtitle: Text('${_dailySummaryHour.toString().padLeft(2, '0')}:${_dailySummaryMinute.toString().padLeft(2, '0')}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pickTime(
                    initial: TimeOfDay(hour: _dailySummaryHour, minute: _dailySummaryMinute),
                    onPicked: (t) => setState(() {
                      _dailySummaryHour = t.hour;
                      _dailySummaryMinute = t.minute;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Month start reminder
          _SectionHeader(title: 'Month-Start Review'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Enabled'),
                  subtitle: const Text('Reminder to review invoices at month start'),
                  value: true,
                  onChanged: null,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.calendar_today, color: AppColors.primary),
                  title: const Text('Day of Month'),
                  subtitle: Text('Day $_monthStartDay'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pickDay(),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.access_time, color: AppColors.primary),
                  title: const Text('Time'),
                  subtitle: Text('${_monthStartHour.toString().padLeft(2, '0')}:${_monthStartMinute.toString().padLeft(2, '0')}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pickTime(
                    initial: TimeOfDay(hour: _monthStartHour, minute: _monthStartMinute),
                    onPicked: (t) => setState(() {
                      _monthStartHour = t.hour;
                      _monthStartMinute = t.minute;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Due tomorrow
          _SectionHeader(title: 'Payments Due Tomorrow'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Enabled'),
                  subtitle: const Text('Notification for payments due tomorrow'),
                  value: _dueTomorrowEnabled,
                  onChanged: (v) => setState(() => _dueTomorrowEnabled = v),
                  activeColor: AppColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Save button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Save Notification Settings'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTime({
    required TimeOfDay initial,
    required ValueChanged<TimeOfDay> onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      onPicked(picked);
    }
  }

  Future<void> _pickDay() async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Month-Start Day'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(28, (i) => i + 1).map((day) {
            return RadioListTile<int>(
              title: Text('Day $day'),
              value: day,
              groupValue: _monthStartDay,
              onChanged: (v) => Navigator.pop(context, v),
            );
          }).toList(),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _monthStartDay = result);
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
