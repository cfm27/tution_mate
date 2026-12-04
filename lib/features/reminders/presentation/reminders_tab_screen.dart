import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../reminders/domain/reminder_entities.dart';
import 'reminder_providers.dart';
import 'smart_reminder_list_screen.dart';

/// Reminders tab (could also live under More)
class RemindersTabScreen extends ConsumerWidget {
  const RemindersTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const SmartReminderListScreen();
  }
}
