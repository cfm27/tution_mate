import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../onboarding/presentation/providers.dart';
import '../data/notification_service.dart';
import '../data/reminder_repository.dart';
import '../data/reminder_template_engine.dart';
import '../domain/reminder_entities.dart';

/// Provider for notification service.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// Provider for reminder repository.
final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ReminderRepository(db);
});

/// Watch all templates.
final reminderTemplatesProvider = StreamProvider<List<ReminderTemplate>>((ref) {
  final repo = ref.watch(reminderRepositoryProvider);
  return repo.watchTemplates();
});

/// Selected tone for reminder composition.
final selectedToneProvider = StateProvider<ReminderTone>((ref) => ReminderTone.neutral);

/// Selected language for reminder composition.
final selectedLanguageProvider = StateProvider<String>((ref) => 'en');

/// Currently selected student for bulk reminder flow.
final bulkReminderStudentIdProvider = StateProvider<String?>((ref) => null);

/// Watch reminders for a student.
final studentRemindersProvider =
    StreamProvider.family<List<ReminderLog>, String>((ref, studentId) {
  final repo = ref.watch(reminderRepositoryProvider);
  return repo.watchStudentReminders(studentId);
});
