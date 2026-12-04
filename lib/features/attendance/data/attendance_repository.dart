import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/attendance_entities.dart';

/// Repository for attendance records and queries.
class AttendanceRepository {
  AttendanceRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  // ── CRUD ────────────────────────────────────────────────────────

  /// Watch attendance for a batch on a specific date.
  Stream<List<AttendanceRecord>> watchAttendanceForBatchAndDate(
      String batchId, DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return (_db.select(_db.attendances)
          ..where((a) =>
              a.batchId.equals(batchId) & a.date.equals(normalized)))
        .map((rows) => rows.map(_fromRow).toList());
  }

  /// Get attendance for a batch on a specific date (one-time).
  Future<List<AttendanceRecord>> getAttendanceForBatchAndDate(
      String batchId, DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final rows = await (_db.select(_db.attendances)
          ..where((a) =>
              a.batchId.equals(batchId) & a.date.equals(normalized)))
        .get();
    return rows.map(_fromRow).toList();
  }

  /// Get attendance for a student in a batch for a date range.
  Future<List<AttendanceRecord>> getStudentAttendanceInRange({
    required String studentId,
    required String batchId,
    required DateTime start,
    required DateTime end,
  }) async {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final rows = await (_db.select(_db.attendances)
          ..where((a) =>
              a.studentId.equals(studentId) &
              a.batchId.equals(batchId) &
              a.date.isBiggerOrEqualValue(s) &
              a.date.isSmallerOrEqualValue(e))
          ..orderBy([(a) => OrderingTerm((a) => date, OrderingTerm.asc)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  /// Get all attendance for a batch in a month.
  Future<List<AttendanceRecord>> getBatchAttendanceForMonth(
      String batchId, int year, int month) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0);
    final rows = await (_db.select(_db.attendances)
          ..where((a) =>
              a.batchId.equals(batchId) &
              a.date.isBiggerOrEqualValue(start) &
              a.date.isSmallerOrEqualValue(end))
          ..orderBy([(a) => OrderingTerm((a) => date, OrderingTerm.asc)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  /// Upsert (create or update) an attendance record.
  Future<void> upsertAttendance(AttendanceRecord record) async {
    final normalized = record.normalizedDate;
    final existing = await (_db.select(_db.attendances)
          ..where((a) =>
              a.studentId.equals(record.studentId) &
              a.batchId.equals(record.batchId) &
              a.date.equals(normalized)))
        .getSingleOrNull();

    if (existing != null) {
      await _db.update(_db.attendances).replace(
            AttendancesCompanion(
              id: Value(record.id),
              studentId: Value(record.studentId),
              batchId: Value(record.batchId),
              date: Value(normalized),
              status: Value(record.status.name),
              note: Value(record.note),
              createdAt: Value(record.createdAt),
              updatedAt: Value(DateTime.now()),
            ),
          );
    } else {
      await _db.into(_db.attendances).insert(
            AttendancesCompanion.insert(
              id: Value(record.id),
              studentId: Value(record.studentId),
              batchId: Value(record.batchId),
              date: Value(normalized),
              status: Value(record.status.name),
              note: Value(record.note),
              createdAt: Value(record.createdAt),
              updatedAt: Value(DateTime.now()),
            ),
          );
    }
  }

  /// Mark all present for a batch on a date.
  Future<void> markAllPresent(String batchId, DateTime date, List<String> studentIds) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final now = DateTime.now();

    for (final studentId in studentIds) {
      final existing = await (_db.select(_db.attendances)
            ..where((a) =>
                a.studentId.equals(studentId) &
                a.batchId.equals(batchId) &
                a.date.equals(normalized)))
          .getSingleOrNull();

      if (existing != null) {
        await _db.update(_db.attendances).replace(
              AttendancesCompanion(
                id: Value(existing.id),
                studentId: Value(studentId),
                batchId: Value(batchId),
                date: Value(normalized),
                status: Value(AttendanceStatus.present.name),
                note: Value(existing.note),
                createdAt: Value(existing.createdAt),
                updatedAt: Value(now),
              ),
            );
      } else {
        await _db.into(_db.attendances).insert(
              AttendancesCompanion.insert(
                id: Value(_uuid.v4()),
                studentId: Value(studentId),
                batchId: Value(batchId),
                date: Value(normalized),
                status: Value(AttendanceStatus.present.name),
                note: const Value(null),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      }
    }
  }

  /// Delete attendance record.
  Future<void> deleteAttendance(String studentId, String batchId, DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    await (_db.delete(_db.attendances)
          ..where((a) =>
              a.studentId.equals(studentId) &
              a.batchId.equals(batchId) &
              a.date.equals(normalized)))
        .go();
  }

  // ── Queries for Reports ──────────────────────────────────────────

  /// Get monthly attendance summary for all students in a batch.
  Future<List<MonthlyAttendanceSummary>> getMonthlySummaryForBatch(
      String batchId, int year, int month) async {
    final records = await getBatchAttendanceForMonth(batchId, year, month);
    final students = await _db.select(_db.students)
      ..where((s) => s.isDeleted.equals(false));

    // Get student names
    final studentRows = await students.get();
    final studentNames = {
      for (var s in studentRows) s.id: s.name
    };

    // Get batch students
    final batchStudents = await (_db.select(_db.studentBatches)
          ..where((sb) => sb.batchId.equals(batchId)))
        .get();
    final batchStudentIds = batchStudents.map((sb) => sb.studentId).toSet();

    // Group by student
    final byStudent = <String, List<AttendanceRecord>>{};
    for (final r in records) {
      byStudent.putIfAbsent(r.studentId, () => []).add(r);
    }

    final summaries = <MonthlyAttendanceSummary>[];
    for (final studentId in batchStudentIds) {
      final studentRecords = byStudent[studentId] ?? [];
      final present = studentRecords.where((r) => r.status == AttendanceStatus.present).length;
      final absent = studentRecords.where((r) => r.status == AttendanceStatus.absent).length;
      final late = studentRecords.where((r) => r.status == AttendanceStatus.late).length;
      final excused = studentRecords.where((r) => r.status == AttendanceStatus.excused).length;
      final totalRecorded = present + absent + late + excused;

      // Classes held = total recorded (we only record when class happens)
      final classesHeld = totalRecorded;
      final percentage = classesHeld > 0
          ? ((present + late) / classesHeld * 100)
          : 0.0;

      summaries.add(MonthlyAttendanceSummary(
        studentId: studentId,
        studentName: studentNames[studentId] ?? 'Unknown',
        batchId: batchId,
        year: year,
        month: month,
        classesHeld: classesHeld,
        presentCount: present,
        absentCount: absent,
        lateCount: late,
        excusedCount: excused,
        percentage: percentage,
      ));
    }

    return summaries;
  }

  /// Get low attendance students for a batch (below threshold).
  Future<List<LowAttendanceStudent>> getLowAttendanceStudents(
      String batchId, int year, int month, double threshold) async {
    final summaries = await getMonthlySummaryForBatch(batchId, year, month);
    return summaries
        .where((s) => s.percentage < threshold)
        .map((s) => LowAttendanceStudent(
              studentId: s.studentId,
              studentName: s.studentName,
              batchId: s.batchId,
              percentage: s.percentage,
              classesMissed: s.absentCount + s.lateCount,
            ))
        .toList()
      ..sort((a, b) => a.percentage.compareTo(b.percentage));
  }

  /// Get all attendance for a batch in a month (for sheet export).
  Future<List<AttendanceSheetRow>> getAttendanceSheetForBatch(
      String batchId, int year, int month) async {
    final records = await getBatchAttendanceForMonth(batchId, year, month);
    final students = await _db.select(_db.students)
      ..where((s) => s.isDeleted.equals(false));
    final studentRows = await students.get();
    final studentNames = {for (var s in studentRows) s.id: s.name};

    // Get all dates in the month that have attendance
    final dates = records.map((r) => r.normalizedDate).toSet().toList()..sort();

    // Group by student
    final byStudent = <String, Map<DateTime, AttendanceRecord>>{};
    for (final r in records) {
      byStudent.putIfAbsent(r.studentId, () => {})[r.normalizedDate] = r;
    }

    final batchStudents = await (_db.select(_db.studentBatches)
          ..where((sb) => sb.batchId.equals(batchId)))
        .get();
    final batchStudentIds = batchStudents.map((sb) => sb.studentId).toList();

    final rows = <AttendanceSheetRow>[];
    for (final studentId in batchStudentIds) {
      final name = studentNames[studentId] ?? 'Unknown';
      final studentRecord = byStudent[studentId] ?? {};
      final daily = <DateTime, AttendanceStatus>{};
      for (final date in dates) {
        daily[date] = studentRecord[date]?.status ?? AttendanceStatus.absent;
      }
      rows.add(AttendanceSheetRow(
        studentId: studentId,
        studentName: name,
        dailyStatus: daily,
        dates: dates,
      ));
    }

    return rows;
  }

  AttendanceRecord _fromRow(AttendanceRecord row) => AttendanceRecord(
        id: row.id,
        studentId: row.studentId,
        batchId: row.batchId,
        date: row.date,
        status: AttendanceStatus.values.byName(row.status),
        note: row.note,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );
}

/// Row for attendance sheet export.
class AttendanceSheetRow {
  final String studentId;
  final String studentName;
  final Map<DateTime, AttendanceStatus> dailyStatus;
  final List<DateTime> dates;

  AttendanceSheetRow({
    required this.studentId,
    required this.studentName,
    required this.dailyStatus,
    required this.dates,
  });
}
