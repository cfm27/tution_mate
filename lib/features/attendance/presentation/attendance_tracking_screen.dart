import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart'
    show AppColors, AppRadii;
import '../../batches/domain/batch_entity.dart';
import '../../batches/presentation/batch_providers.dart';
import '../data/attendance_repository.dart';
import '../domain/attendance_entities.dart';
import 'attendance_providers.dart';
import 'attendance_calendar_screen.dart';

/// Attendance tracking screen: pick batch + date, one-tap toggles.
class AttendanceTrackingScreen extends ConsumerStatefulWidget {
  const AttendanceTrackingScreen({super.key});

  @override
  ConsumerState<AttendanceTrackingScreen> createState() =>
      _AttendanceTrackingScreenState();
}

class _AttendanceTrackingScreenState
    extends ConsumerState<AttendanceTrackingScreen> {
  final _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    final batchId = ref.watch(selectedBatchProvider);
    final date = ref.watch(selectedDateProvider);
    final batchesAsync = ref.watch(activeBatchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
      ),
      body: Column(
        children: [
          // Batch + Date selector
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Batch dropdown
                Expanded(
                  child: batchesAsync.when(
                    data: (batches) {
                      if (batches.isEmpty) {
                        return const InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'No batches',
                            border: OutlineInputBorder(),
                          ),
                        );
                      }
                      return DropdownButtonFormField<String>(
                        value: batchId,
                        decoration: const InputDecoration(
                          labelText: 'Batch',
                          border: OutlineInputBorder(),
                        ),
                        items: batches.map((b) {
                          return DropdownMenuItem(
                            value: b.id,
                            child: Text(b.name),
                          );
                        }).toList(),
                        onChanged: (v) {
                          ref.read(selectedBatchProvider.notifier).state = v;
                        },
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Text('Error loading batches'),
                  ),
                ),
                const SizedBox(width: 12),
                // Date picker
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      ref.read(selectedDateProvider.notifier).state = picked;
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      DateFormat('dd MMM yyyy').format(date),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Count summary
          if (batchId != null)
            _CountSummary(
              batchId: batchId,
              date: date,
            ),

          // Student list
          if (batchId != null)
            Expanded(
              child: _StudentAttendanceList(
                batchId: batchId,
                date: date,
              ),
            )
          else
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.groups, size: 64, color: AppColors.mutedText),
                    const SizedBox(height: 16),
                    Text('Select a batch to take attendance',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: batchId != null
          ? FloatingActionButton.extended(
              onPressed: () {
                context.go('/attendance/calendar');
              },
              label: const Text('Calendar View'),
              icon: const Icon(Icons.calendar_month),
            )
          : null,
    );
  }
}

class _CountSummary extends ConsumerWidget {
  const _CountSummary({required this.batchId, required this.date});

  final String batchId;
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendanceAsync = ref.watch(batchDateAttendanceProvider(
      (batchId: batchId, date: date),
    ));

    return attendanceAsync.when(
      data: (records) {
        final present = records.where((r) => r.status == AttendanceStatus.present).length;
        final absent = records.where((r) => r.status == AttendanceStatus.absent).length;
        final late = records.where((r) => r.status == AttendanceStatus.late).length;
        final excused = records.where((r) => r.status == AttendanceStatus.excused).length;
        final total = records.length;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _CountChip(label: 'Total', value: total, color: AppColors.text),
              _CountChip(label: 'Present', value: present, color: AppColors.success),
              _CountChip(label: 'Absent', value: absent, color: AppColors.danger),
              _CountChip(label: 'Late', value: late, color: AppColors.warning),
              _CountChip(label: 'Excused', value: excused, color: AppColors.mutedText),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 80, child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Error: $e', style: TextStyle(color: AppColors.danger)),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: AppColors.mutedText),
        ),
      ],
    );
  }
}

class _StudentAttendanceList extends ConsumerWidget {
  const _StudentAttendanceList({required this.batchId, required this.date});

  final String batchId;
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendanceAsync = ref.watch(batchDateAttendanceProvider(
      (batchId: batchId, date: date),
    ));

    return attendanceAsync.when(
      data: (records) {
        // Build a map for quick lookup
        final attendanceMap = {for (var r in records) r.studentId: r};

        return StreamBuilder<List<dynamic>>(
          stream: ref.watch(attendanceRepositoryProvider)
              ._db.select(ref.watch(attendanceRepositoryProvider)._db.students)
            ..where((s) => s.isDeleted.equals(false))
            ..join([
              innerJoin(
                ref.watch(attendanceRepositoryProvider)._db.studentBatches,
                ref.watch(attendanceRepositoryProvider)._db.studentBatches.studentId
                    .equalsExp(ref.watch(attendanceRepositoryProvider)._db.students.id),
              ),
            ]..where(ref.watch(attendanceRepositoryProvider)._db.studentBatches.batchId
                .equals(batchId))
            ..orderBy([(s) => OrderingTerm((s) => name, OrderingTerm.asc)])
            .map((rows) => rows.map((row) => row.readTable(ref.watch(attendanceRepositoryProvider)._db.students)).toList()),
          builder: (context, studentSnapshot) {
            if (!studentSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final students = studentSnapshot.data!;
            if (students.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.people_outline, size: 64, color: AppColors.mutedText),
                    const SizedBox(height: 16),
                    Text('No students in this batch',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              );
            }

            return ListView.builder(
              itemCount: students.length,
              itemBuilder: (context, i) {
                final student = students[i];
                final record = attendanceMap[student.id];
                final status = record?.status ?? AttendanceStatus.absent;
                return _AttendanceTile(
                  studentId: student.id,
                  studentName: student.name,
                  batchId: batchId,
                  date: date,
                  currentStatus: status,
                );
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _AttendanceTile extends ConsumerWidget {
  const _AttendanceTile({
    required this.studentId,
    required this.studentName,
    required this.batchId,
    required this.date,
    required this.currentStatus,
  });

  final String studentId;
  final String studentName;
  final String batchId;
  final DateTime date;
  final AttendanceStatus currentStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Avatar/initials
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              child: Text(
                studentName.isNotEmpty ? studentName[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Name
            Expanded(
              child: Text(
                studentName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            // Status toggles - big thumb-friendly
            _StatusToggle(
              label: 'P',
              status: AttendanceStatus.present,
              currentStatus: currentStatus,
              color: AppColors.success,
              onTap: () => _update(ref, AttendanceStatus.present),
            ),
            const SizedBox(width: 6),
            _StatusToggle(
              label: 'A',
              status: AttendanceStatus.absent,
              currentStatus: currentStatus,
              color: AppColors.danger,
              onTap: () => _update(ref, AttendanceStatus.absent),
            ),
            const SizedBox(width: 6),
            _StatusToggle(
              label: 'L',
              status: AttendanceStatus.late,
              currentStatus: currentStatus,
              color: AppColors.warning,
              onTap: () => _update(ref, AttendanceStatus.late),
            ),
            const SizedBox(width: 6),
            _StatusToggle(
              label: 'E',
              status: AttendanceStatus.excused,
              currentStatus: currentStatus,
              color: AppColors.mutedText,
              onTap: () => _update(ref, AttendanceStatus.excused),
            ),
          ],
        ),
      ),
    );
  }

  void _update(WidgetRef ref, AttendanceStatus status) async {
    final repo = ref.read(attendanceRepositoryProvider);
    final normalized = DateTime(date.year, date.month, date.day);

    await repo.upsertAttendance(AttendanceRecord(
      id: '', // will be generated if new
      studentId: studentId,
      batchId: batchId,
      date: normalized,
      status: status,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
  }
}

class _StatusToggle extends StatelessWidget {
  const _StatusToggle({
    required this.label,
    required this.status,
    required this.currentStatus,
    required this.color,
    required this.onTap,
  });

  final String label;
  final AttendanceStatus status;
  final AttendanceStatus currentStatus;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSelected = currentStatus == status;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? color : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : AppColors.border,
              width: isSelected ? 0 : 2,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
