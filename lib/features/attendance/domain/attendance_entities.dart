import 'package:equatable/equatable.dart';

/// Attendance status for a student on a given day.
enum AttendanceStatus { present, absent, late, excused }

/// Attendance record for a student in a batch on a specific date.
class AttendanceRecord extends Equatable {
  final String id;
  final String studentId;
  final String batchId;
  final DateTime date; // date only (time component ignored)
  final AttendanceStatus status;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.batchId,
    required this.date,
    this.status = AttendanceStatus.present,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id, studentId, batchId, date, status, note, createdAt, updatedAt,
      ];

  AttendanceRecord copyWith({
    String? id,
    String? studentId,
    String? batchId,
    DateTime? date,
    AttendanceStatus? status,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      batchId: batchId ?? this.batchId,
      date: date ?? this.date,
      status: status ?? this.status,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Normalized date (time set to 00:00:00).
  DateTime get normalizedDate => DateTime(date.year, date.month, date.day);

  String get statusLabel {
    switch (status) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.late:
        return 'Late';
      case AttendanceStatus.excused:
        return 'Excused';
    }
  }

  String get statusShort {
    switch (status) {
      case AttendanceStatus.present:
        return 'P';
      case AttendanceStatus.absent:
        return 'A';
      case AttendanceStatus.late:
        return 'L';
      case AttendanceStatus.excused:
        return 'E';
    }
  }
}

/// Monthly attendance summary for a student.
class MonthlyAttendanceSummary {
  final String studentId;
  final String studentName;
  final String batchId;
  final int year;
  final int month;
  final int classesHeld;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final int excusedCount;
  final double percentage;

  const MonthlyAttendanceSummary({
    required this.studentId,
    required this.studentName,
    required this.batchId,
    required this.year,
    required this.month,
    required this.classesHeld,
    required this.presentCount,
    required this.absentCount,
    required this.lateCount,
    required this.excusedCount,
    required this.percentage,
  });

  int get totalRecorded => presentCount + absentCount + lateCount + excusedCount;
}

/// Low attendance student for reports.
class LowAttendanceStudent {
  final String studentId;
  final String studentName;
  final String batchId;
  final double percentage;
  final int classesMissed;

  const LowAttendanceStudent({
    required this.studentId,
    required this.studentName,
    required this.batchId,
    required this.percentage,
    required this.classesMissed,
  });
}

/// Billing mode for a batch.
enum BillingMode { monthlyFixed, perClass }

/// Batch billing configuration.
class BatchBillingConfig {
  final String batchId;
  final BillingMode mode;
  final double monthlyFixedFee; // used when mode == monthlyFixed
  final double perClassFee; // used when mode == perClass
  final int minClassesPerMonth; // minimum classes to bill for

  const BatchBillingConfig({
    required this.batchId,
    this.mode = BillingMode.monthlyFixed,
    this.monthlyFixedFee = 0,
    this.perClassFee = 0,
    this.minClassesPerMonth = 0,
  });

  /// Calculate fee for a student based on attendance.
  double calculateFee(MonthlyAttendanceSummary attendance) {
    switch (mode) {
      case BillingMode.monthlyFixed:
        return monthlyFixedFee;
      case BillingMode.perClass:
        final billableClasses = attendance.presentCount + attendance.lateCount;
        final classes = billableClasses < minClassesPerMonth
            ? minClassesPerMonth
            : billableClasses;
        return classes * perClassFee;
    }
  }
}
