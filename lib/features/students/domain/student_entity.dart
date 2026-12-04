import 'package:equatable/equatable.dart';

/// A student enrolled in the tuition center.
class Student extends Equatable {
  final String id;
  final String name;
  final String? photoPath;
  final String? guardianName;
  final String? guardianPhone;
  final String? studentPhone;
  final String? address;
  final String? school;
  final String? classLevel;
  final DateTime? joinedOn;
  final String status; // active, paused, left
  final String? notes;
  final double? monthlyFeeOverride;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  const Student({
    required this.id,
    required this.name,
    this.photoPath,
    this.guardianName,
    this.guardianPhone,
    this.studentPhone,
    this.address,
    this.school,
    this.classLevel,
    this.joinedOn,
    this.status = 'active',
    this.notes,
    this.monthlyFeeOverride,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  @override
  List<Object?> get props => [
        id, name, photoPath, guardianName, guardianPhone, studentPhone,
        address, school, classLevel, joinedOn, status, notes,
        monthlyFeeOverride, createdAt, updatedAt, isDeleted,
      ];

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return '?';
  }

  String get displayPhone => guardianPhone ?? studentPhone ?? '';

  bool get isActive => status == 'active';

  Student copyWith({
    String? id,
    String? name,
    String? photoPath,
    String? guardianName,
    String? guardianPhone,
    String? studentPhone,
    String? address,
    String? school,
    String? classLevel,
    DateTime? joinedOn,
    String? status,
    String? notes,
    double? monthlyFeeOverride,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return Student(
      id: id ?? this.id,
      name: name ?? this.name,
      photoPath: photoPath ?? this.photoPath,
      guardianName: guardianName ?? this.guardianName,
      guardianPhone: guardianPhone ?? this.guardianPhone,
      studentPhone: studentPhone ?? this.studentPhone,
      address: address ?? this.address,
      school: school ?? this.school,
      classLevel: classLevel ?? this.classLevel,
      joinedOn: joinedOn ?? this.joinedOn,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      monthlyFeeOverride: monthlyFeeOverride ?? this.monthlyFeeOverride,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}

/// Fee status for a student for a given month.
enum FeeStatus { paid, partial, due, upcoming, none }

/// Summary of a student's fees for a month.
class StudentFeeSummary {
  final String studentId;
  final String periodMonth; // YYYY-MM
  final double invoiceAmount;
  final double discount;
  final double lateFee;
  final double totalPaid;
  final double balance;
  final FeeStatus status;

  const StudentFeeSummary({
    required this.studentId,
    required this.periodMonth,
    required this.invoiceAmount,
    required this.discount,
    required this.lateFee,
    required this.totalPaid,
    required this.balance,
    required this.status,
  });
}
