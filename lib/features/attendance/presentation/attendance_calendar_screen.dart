import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../data/attendance_repository.dart';
import '../domain/attendance_entities.dart';
import 'attendance_providers.dart';

/// Student calendar view: monthly colored dots + attendance percentage.
class AttendanceCalendarScreen extends ConsumerStatefulWidget {
  const AttendanceCalendarScreen({super.key});

  @override
  ConsumerState<AttendanceCalendarScreen> createState() =>
      _AttendanceCalendarScreenState();
}

class _AttendanceCalendarScreenState
    extends ConsumerState<AttendanceCalendarScreen> {
  DateTime _focusedMonth = DateTime.now();
  String? _selectedBatchId;
  String? _selectedStudentId;

  @override
  Widget build(BuildContext context) {
    final batchesAsync = ref.watch(activeBatchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Calendar'),
      ),
      body: Column(
        children: [
          // Batch selector
          Padding(
            padding: const EdgeInsets.all(16),
            child: batchesAsync.when(
              data: (batches) {
                return DropdownButtonFormField<String>(
                  value: _selectedBatchId,
                  decoration: const InputDecoration(
                    labelText: 'Batch',
                    border: OutlineInputBorder(),
                  ),
                  items: batches.map((b) {
                    return DropdownMenuItem(value: b.id, child: Text(b.name));
                  }).toList(),
                  onChanged: (v) {
                    setState(() {
                      _selectedBatchId = v;
                      _selectedStudentId = null;
                    });
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text('Error loading batches'),
            ),
          ),

          if (_selectedBatchId != null) ...[
            // Student selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _StudentSelector(
                batchId: _selectedBatchId!,
                selectedStudentId: _selectedStudentId,
                onChanged: (id) => setState(() => _selectedStudentId = id),
              ),
            ),

            const SizedBox(height: 16),

            // Calendar
            if (_selectedStudentId != null)
              _AttendanceCalendar(
                studentId: _selectedStudentId!,
                batchId: _selectedBatchId!,
                focusedMonth: _focusedMonth,
                onMonthChanged: (m) => setState(() => _focusedMonth = m),
              )
            else
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.person_search, size: 64, color: AppColors.mutedText),
                      const SizedBox(height: 16),
                      Text('Select a student to view calendar',
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                ),
              ),
          ] else
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_month, size: 64, color: AppColors.mutedText),
                    const SizedBox(height: 16),
                    Text('Select a batch to view attendance calendar',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StudentSelector extends ConsumerWidget {
  const _StudentSelector({
    required this.batchId,
    required this.selectedStudentId,
    required this.onChanged,
  });

  final String batchId;
  final String? selectedStudentId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use the studentsInBatchProvider
    final studentsAsync = ref.watch(studentsInBatchProvider(batchId));

    return studentsAsync.when(
      data: (students) {
        return DropdownButtonFormField<String>(
          value: selectedStudentId,
          decoration: const InputDecoration(
            labelText: 'Student',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(value: null, child: Text('Select student')),
            ...students.map((s) {
              return DropdownMenuItem(value: s.id, child: Text(s.name));
            }),
          ],
          onChanged: onChanged,
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Error: $e'),
    );
  }
}

class _AttendanceCalendar extends ConsumerWidget {
  const _AttendanceCalendar({
    required this.studentId,
    required this.batchId,
    required this.focusedMonth,
    required this.onMonthChanged,
  });

  final String studentId;
  final String batchId;
  final DateTime focusedMonth;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(monthlySummaryProvider((
      batchId: batchId,
      year: focusedMonth.year,
      month: focusedMonth.month,
    )));

    final recordsAsync = ref.watch(attendanceRepositoryProvider)
        .getStudentAttendanceInRange(
          studentId: studentId,
          batchId: batchId,
          start: DateTime(focusedMonth.year, focusedMonth.month, 1),
          end: DateTime(focusedMonth.year, focusedMonth.month + 1, 0),
        );

    return Expanded(
      child: Column(
        children: [
          // Month header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => onMonthChanged(
                      DateTime(focusedMonth.year, focusedMonth.month - 1)),
                ),
                Text(
                  DateFormat('MMMM yyyy').format(focusedMonth),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => onMonthChanged(
                      DateTime(focusedMonth.year, focusedMonth.month + 1)),
                ),
              ],
            ),
          ),

          // Percentage summary
          summaryAsync.when(
            data: (summaries) {
              final studentSummary = summaries.firstWhere(
                (s) => s.studentId == studentId,
                orElse: () => MonthlyAttendanceSummary(
                  studentId: studentId,
                  studentName: '',
                  batchId: batchId,
                  year: focusedMonth.year,
                  month: focusedMonth.month,
                  classesHeld: 0,
                  presentCount: 0,
                  absentCount: 0,
                  lateCount: 0,
                  excusedCount: 0,
                  percentage: 0,
                ),
              );

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _percentageColor(studentSummary.percentage).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(
                      color: _percentageColor(studentSummary.percentage).withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          '${studentSummary.percentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: _percentageColor(studentSummary.percentage),
                          ),
                        ),
                        const Text('Attendance',
                            style: TextStyle(fontSize: 12, color: AppColors.mutedText)),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          '${studentSummary.presentCount + studentSummary.lateCount} / ${studentSummary.classesHeld}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text('Classes Attended',
                            style: TextStyle(fontSize: 12, color: AppColors.mutedText)),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          '${studentSummary.absentCount}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger,
                          ),
                        ),
                        const Text('Missed',
                            style: TextStyle(fontSize: 12, color: AppColors.mutedText)),
                      ],
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
          ),

          // Calendar grid
          Expanded(
            child: FutureBuilder<List<AttendanceRecord>>(
              future: recordsAsync,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final records = snapshot.data!;
                final statusMap = <int, AttendanceStatus>{};
                for (final r in records) {
                  statusMap[r.date.day] = r.status;
                }

                return _CalendarGrid(
                  month: focusedMonth,
                  statusMap: statusMap,
                  onMonthChanged: onMonthChanged,
                );
              },
            ),
          ),

          // Legend
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _LegendDot(color: AppColors.success, label: 'Present'),
                _LegendDot(color: AppColors.danger, label: 'Absent'),
                _LegendDot(color: AppColors.warning, label: 'Late'),
                _LegendDot(color: AppColors.mutedText, label: 'Excused'),
                _LegendDot(color: AppColors.background, label: 'No Class', border: true),
              ],
            ),
          ),
        ],
      );
    }
  }

  Color _percentageColor(double percentage) {
    if (percentage >= 80) return AppColors.success;
    if (percentage >= 60) return AppColors.warning;
    return AppColors.danger;
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.month,
    required this.statusMap,
    required this.onMonthChanged,
  });

  final DateTime month;
  final Map<int, AttendanceStatus> statusMap;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    final daysInMonth = lastDay.day;
    final firstWeekday = firstDay.weekday % 7; // 0 = Sunday

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1,
      ),
      itemCount: firstWeekday + daysInMonth,
      itemBuilder: (context, index) {
        if (index < firstWeekday) {
          // Empty cells before 1st
          return const SizedBox();
        }

        final day = index - firstWeekday + 1;
        final status = statusMap[day];

        return _DayCell(
          day: day,
          status: status,
          isToday: day == DateTime.now().day &&
              month.month == DateTime.now().month &&
              month.year == DateTime.now().year,
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.status,
    required this.isToday,
  });

  final int day;
  final AttendanceStatus? status;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    final hasStatus = status != null;

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: hasStatus ? color.withValues(alpha: 0.15) : null,
        borderRadius: BorderRadius.circular(8),
        border: isToday
            ? Border.all(color: AppColors.primary, width: 2)
            : hasStatus
                ? Border.all(color: color, width: 1)
                : Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontSize: 14,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.normal,
                color: isToday ? AppColors.primary : AppColors.text,
              ),
            ),
            if (hasStatus) ...[
              const SizedBox(height: 4),
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(AttendanceStatus? status) {
    switch (status) {
      case AttendanceStatus.present:
        return AppColors.success;
      case AttendanceStatus.absent:
        return AppColors.danger;
      case AttendanceStatus.late:
        return AppColors.warning;
      case AttendanceStatus.excused:
        return AppColors.mutedText;
      default:
        return AppColors.text;
    }
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.border = false,
  });

  final Color color;
  final String label;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: border ? null : color,
            shape: BoxShape.circle,
            border: border ? Border.all(color: AppColors.border, width: 2) : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.mutedText)),
      ],
    );
  }
}
