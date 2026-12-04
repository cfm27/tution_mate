import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../data/attendance_repository.dart';
import '../domain/attendance_entities.dart';

/// Provider for attendance repository.
final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return AttendanceRepository(db);
});

/// Currently selected batch for attendance tracking.
final selectedBatchProvider = StateProvider<String?>((ref) => null);

/// Currently selected date for attendance tracking.
final selectedDateProvider = StateProvider<DateTime>((ref) {
  return DateTime.now();
});

/// Attendance records for the selected batch + date.
final batchDateAttendanceProvider = StreamProvider.family<
    List<AttendanceRecord>, ({String batchId, DateTime date})>((ref, params) {
  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.watchAttendanceForBatchAndDate(params.batchId, params.date);
});

/// Monthly attendance summary for a batch.
final monthlySummaryProvider =
    FutureProvider.family<List<MonthlyAttendanceSummary>, ({String batchId, int year, int month})>((ref, params) {
  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.getMonthlySummaryForBatch(params.batchId, params.year, params.month);
});

/// Low attendance students for a batch.
final lowAttendanceProvider =
    FutureProvider.family<List<LowAttendanceStudent>, ({String batchId, int year, int month, double threshold})>((ref, params) {
  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.getLowAttendanceStudents(params.batchId, params.year, params.month, params.threshold);
});

/// Attendance sheet for batch export.
final attendanceSheetProvider =
    FutureProvider.family<List<AttendanceSheetRow>, ({String batchId, int year, int month})>((ref, params) {
  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.getAttendanceSheetForBatch(params.batchId, params.year, params.month);
});
