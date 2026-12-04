import 'package:equatable/equatable.dart';

/// A batch (class group) that students belong to.
class Batch extends Equatable {
  final String id;
  final String name;
  final String? subject;
  final String? classLevel;
  final List<String> scheduleDays; // weekday names
  final String? startTime; // HH:mm
  final String? endTime; // HH:mm
  final double defaultMonthlyFee;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Batch({
    required this.id,
    required this.name,
    this.subject,
    this.classLevel,
    this.scheduleDays = const [],
    this.startTime,
    this.endTime,
    this.defaultMonthlyFee = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id, name, subject, classLevel, scheduleDays, startTime, endTime,
        defaultMonthlyFee, isActive, createdAt, updatedAt,
      ];

  Batch copyWith({
    String? id,
    String? name,
    String? subject,
    String? classLevel,
    List<String>? scheduleDays,
    String? startTime,
    String? endTime,
    double? defaultMonthlyFee,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Batch(
      id: id ?? this.id,
      name: name ?? this.name,
      subject: subject ?? this.subject,
      classLevel: classLevel ?? this.classLevel,
      scheduleDays: scheduleDays ?? this.scheduleDays,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      defaultMonthlyFee: defaultMonthlyFee ?? this.defaultMonthlyFee,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Summary stats shown on batch detail screen.
class BatchSummary {
  final int studentCount;
  final int activeStudentCount;
  final double monthlyExpected;
  final double monthlyCollected;
  final double monthlyDue;

  const BatchSummary({
    required this.studentCount,
    required this.activeStudentCount,
    required this.monthlyExpected,
    required this.monthlyCollected,
    required this.monthlyDue,
  });
}
