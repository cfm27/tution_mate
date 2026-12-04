import 'package:equatable/equatable.dart';

/// Tone of a reminder message.
enum ReminderTone { gentle, neutral, firm }

/// Channel through which a reminder was sent.
enum ReminderChannel { whatsapp, sms }

/// A reminder template with variables and tone variants.
class ReminderTemplate extends Equatable {
  final String id;
  final String name;
  final String language; // 'en' | 'bn'
  final ReminderTone tone;
  final String body; // template with {variables}
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ReminderTemplate({
    required this.id,
    required this.name,
    required this.language,
    required this.tone,
    required this.body,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id, name, language, tone, body, isActive, createdAt, updatedAt,
      ];

  ReminderTemplate copyWith({
    String? id,
    String? name,
    String? language,
    ReminderTone? tone,
    String? body,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ReminderTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      language: language ?? this.language,
      tone: tone ?? this.tone,
      body: body ?? this.body,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A reminder sent to a guardian (logged for audit + anti-spam).
class ReminderLog extends Equatable {
  final String id;
  final String studentId;
  final String? invoiceId;
  final ReminderChannel channel;
  final String message;
  final DateTime sentAt;
  final DateTime createdAt;

  const ReminderLog({
    required this.id,
    required this.studentId,
    this.invoiceId,
    required this.channel,
    required this.message,
    required this.sentAt,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id, studentId, invoiceId, channel, message, sentAt, createdAt,
      ];
}

/// Data needed to fill a template for a specific student/invoice.
class ReminderContext extends Equatable {
  final String studentName;
  final String guardianName;
  final String periodMonth; // formatted e.g. "January 2026"
  final double amount;
  final DateTime dueDate;
  final String teacherName;
  final String instituteName;

  const ReminderContext({
    required this.studentName,
    required this.guardianName,
    required this.periodMonth,
    required this.amount,
    required this.dueDate,
    required this.teacherName,
    required this.instituteName,
  });

  @override
  List<Object?> get props => [
        studentName, guardianName, periodMonth, amount, dueDate,
        teacherName, instituteName,
      ];
}

/// A student who should be reminded, ranked by urgency.
class ReminderCandidate extends Equatable {
  final String studentId;
  final String studentName;
  final String guardianName;
  final String guardianPhone;
  final String invoiceId;
  final String periodMonth;
  final double amount;
  final DateTime dueDate;
  final int overdueDays;
  final DateTime? lastRemindedAt;

  const ReminderCandidate({
    required this.studentId,
    required this.studentName,
    required this.guardianName,
    required this.guardianPhone,
    required this.invoiceId,
    required this.periodMonth,
    required this.amount,
    required this.dueDate,
    required this.overdueDays,
    this.lastRemindedAt,
  });

  @override
  List<Object?> get props => [
        studentId, studentName, guardianName, guardianPhone, invoiceId,
        periodMonth, amount, dueDate, overdueDays, lastRemindedAt,
      ];

  /// "Last reminded 3 days ago" or "Never reminded".
  String get lastRemindedLabel {
    if (lastRemindedAt == null) return 'Never reminded';
    final days = DateTime.now().difference(lastRemindedAt!).inDays;
    if (days == 0) return 'Reminded today';
    if (days == 1) return 'Reminded yesterday';
    return 'Last reminded $days days ago';
  }

  /// Urgency score for ranking (higher = more urgent).
  double get urgencyScore {
    final overdueWeight = overdueDays * 10.0;
    final amountWeight = amount / 100.0;
    // Penalize recently reminded to avoid spam
    final spamPenalty = lastRemindedAt != null
        ? DateTime.now().difference(lastRemindedAt!).inDays * 5.0
        : 0.0;
    return overdueWeight + amountWeight - spamPenalty;
  }
}
