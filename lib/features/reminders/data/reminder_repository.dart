import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/reminder_entities.dart';

/// Repository for reminder logs and templates.
class ReminderRepository {
  ReminderRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  // ── Reminder Log ─────────────────────────────────────────────────

  /// Log a reminder that was sent.
  Future<void> logReminder({
    required String studentId,
    String? invoiceId,
    required ReminderChannel channel,
    required String message,
  }) async {
    await _db.into(_db.remindersLog).insert(
          RemindersLogCompanion.insert(
            id: Value(_uuid.v4()),
            studentId: Value(studentId),
            invoiceId: Value(invoiceId),
            channel: Value(channel.name),
            sentAt: Value(DateTime.now()),
            message: Value(message),
            createdAt: Value(DateTime.now()),
          ),
        );
  }

  /// Get the last reminder for a student (for "last reminded X days ago").
  Future<ReminderLog?> getLastReminderForStudent(String studentId) async {
    final row = await (_db.select(_db.remindersLog)
          ..where((r) => r.studentId.equals(studentId))
          ..orderBy([(r) => OrderingTerm((r) => sentAt, OrderingTerm.desc)])
          ..limit(1))
        .getSingleOrNull();
    return row != null ? _logFromRow(row) : null;
  }

  /// Get the last reminder for a specific invoice.
  Future<ReminderLog?> getLastReminderForInvoice(String invoiceId) async {
    final row = await (_db.select(_db.remindersLog)
          ..where((r) => r.invoiceId.equals(invoiceId))
          ..orderBy([(r) => OrderingTerm((r) => sentAt, OrderingTerm.desc)])
          ..limit(1))
        .getSingleOrNull();
    return row != null ? _logFromRow(row) : null;
  }

  /// Watch all reminders for a student.
  Stream<List<ReminderLog>> watchStudentReminders(String studentId) {
    return (_db.select(_db.remindersLog)
          ..where((r) => r.studentId.equals(studentId))
          ..orderBy([(r) => OrderingTerm((r) => sentAt, OrderingTerm.desc)]))
        .map((rows) => rows.map(_logFromRow).toList());
  }

  /// Count reminders sent to a student in the last N days.
  Future<int> countRecentReminders(String studentId, int days) async {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final rows = await (_db.select(_db.remindersLog)
          ..where((r) =>
              r.studentId.equals(studentId) & r.sentAt.isBiggerOrEqualValue(cutoff)))
        .get();
    return rows.length;
  }

  // ── Templates ────────────────────────────────────────────────────

  /// Watch all templates.
  Stream<List<ReminderTemplate>> watchTemplates() {
    return (_db.select(_db.reminderTemplates)
          ..orderBy([
            (t) => OrderingTerm((t) => language, OrderingTerm.asc),
            (t) => OrderingTerm((t) => tone, OrderingTerm.asc),
          ]))
        .map((rows) => rows.map(_templateFromRow).toList());
  }

  /// Get a template by id.
  Future<ReminderTemplate?> getTemplate(String id) async {
    final row = await (_db.select(_db.reminderTemplates)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row != null ? _templateFromRow(row) : null;
  }

  /// Create a template.
  Future<String> createTemplate(ReminderTemplate template) async {
    final id = _uuid.v4();
    await _db.into(_db.reminderTemplates).insert(
          ReminderTemplatesCompanion.insert(
            id: Value(id),
            name: Value(template.name),
            language: Value(template.language),
            tone: Value(template.tone.name),
            body: Value(template.body),
            isActive: Value(template.isActive),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ),
        );
    return id;
  }

  /// Update a template.
  Future<void> updateTemplate(ReminderTemplate template) async {
    await _db.update(_db.reminderTemplates).replace(
          ReminderTemplatesCompanion(
            id: Value(template.id),
            name: Value(template.name),
            language: Value(template.language),
            tone: Value(template.tone.name),
            body: Value(template.body),
            isActive: Value(template.isActive),
            createdAt: Value(template.createdAt),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  /// Delete a template.
  Future<void> deleteTemplate(String id) async {
    await (_db.delete(_db.reminderTemplates)
          ..where((t) => t.id.equals(id)))
        .go();
  }

  /// Seed default templates if none exist.
  Future<void> seedDefaults(Map<String, String> defaults) async {
    final existing = await _db.select(_db.reminderTemplates).get();
    if (existing.isNotEmpty) return;

    for (final entry in defaults.entries) {
      final parts = entry.key.split('-');
      final language = parts[0];
      final tone = parts[1];
      await _db.into(_db.reminderTemplates).insert(
            ReminderTemplatesCompanion.insert(
              id: Value(_uuid.v4()),
              name: Value('${language.toUpperCase()} ${tone[0].toUpperCase()}${tone.substring(1)}'),
              language: Value(language),
              tone: Value(tone),
              body: Value(entry.value),
              isActive: const Value(true),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
          );
    }
  }

  ReminderLog _logFromRow(ReminderLog row) => ReminderLog(
        id: row.id,
        studentId: row.studentId,
        invoiceId: row.invoiceId,
        channel: ReminderChannel.values.byName(row.channel),
        message: row.message,
        sentAt: row.sentAt,
        createdAt: row.createdAt,
      );

  ReminderTemplate _templateFromRow(ReminderTemplate row) => ReminderTemplate(
        id: row.id,
        name: row.name,
        language: row.language,
        tone: ReminderTone.values.byName(row.tone),
        body: row.body,
        isActive: row.isActive,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );
}
