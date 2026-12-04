import 'package:equatable/equatable.dart';

/// Teacher profile information.
class TeacherProfile extends Equatable {
  final String id;
  final String name;
  final String? phone;
  final String? instituteName;
  final String? logoPath;
  final String currency;
  final String language;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TeacherProfile({
    required this.id,
    required this.name,
    this.phone,
    this.instituteName,
    this.logoPath,
    this.currency = 'BDT',
    this.language = 'en',
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id, name, phone, instituteName, logoPath, currency, language, createdAt, updatedAt,
      ];

  TeacherProfile copyWith({
    String? id,
    String? name,
    String? phone,
    String? instituteName,
    String? logoPath,
    String? currency,
    String? language,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TeacherProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      instituteName: instituteName ?? this.instituteName,
      logoPath: logoPath ?? this.logoPath,
      currency: currency ?? this.currency,
      language: language ?? this.language,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// App settings.
class AppSettings extends Equatable {
  final String currency; // BDT, USD, INR, PKR
  final String language; // en, bn
  final String themeMode; // light, dark, system
  final int defaultBillingDay; // 1-28
  final int lockTimeoutMinutes; // 1, 5, 15, 30, 60
  final bool biometricEnabled;
  final bool pinEnabled;

  // Late fee config
  final bool lateFeeEnabled;
  final int lateFeeGraceDays;
  final String lateFeeType; // flat, perDay
  final double lateFeeFlatAmount;
  final double lateFeePerDayAmount;

  // Receipt customization
  final String? receiptLogoPath;
  final String? receiptFooterNote;
  final String? receiptSignaturePath;

  // Notification times
  final int dailySummaryHour; // 0-23
  final int dailySummaryMinute; // 0-59
  final int monthStartDay; // 1-28
  final int monthStartHour; // 0-23
  final int monthStartMinute; // 0-59
  final bool dueTomorrowEnabled;

  // Backup
  final bool autoBackupEnabled;
  final int autoBackupDayOfWeek; // 1-7 (Monday=1)
  final int autoBackupHour; // 0-23
  final int autoBackupMinute; // 0-59

  const AppSettings({
    this.currency = 'BDT',
    this.language = 'en',
    this.themeMode = 'system',
    this.defaultBillingDay = 1,
    this.lockTimeoutMinutes = 1,
    this.biometricEnabled = false,
    this.pinEnabled = false,
    this.lateFeeEnabled = true,
    this.lateFeeGraceDays = 0,
    this.lateFeeType = 'flat',
    this.lateFeeFlatAmount = 0,
    this.lateFeePerDayAmount = 0,
    this.receiptLogoPath,
    this.receiptFooterNote,
    this.receiptSignaturePath,
    this.dailySummaryHour = 9,
    this.dailySummaryMinute = 0,
    this.monthStartDay = 1,
    this.monthStartHour = 9,
    this.monthStartMinute = 0,
    this.dueTomorrowEnabled = true,
    this.autoBackupEnabled = false,
    this.autoBackupDayOfWeek = 1,
    this.autoBackupHour = 2,
    this.autoBackupMinute = 0,
  });

  @override
  List<Object?> get props => [
        currency, language, themeMode, defaultBillingDay, lockTimeoutMinutes,
        biometricEnabled, pinEnabled, lateFeeEnabled, lateFeeGraceDays,
        lateFeeType, lateFeeFlatAmount, lateFeePerDayAmount,
        receiptLogoPath, receiptFooterNote, receiptSignaturePath,
        dailySummaryHour, dailySummaryMinute, monthStartDay, monthStartHour,
        monthStartMinute, dueTomorrowEnabled, autoBackupEnabled,
        autoBackupDayOfWeek, autoBackupHour, autoBackupMinute,
      ];

  AppSettings copyWith({
    String? currency,
    String? language,
    String? themeMode,
    int? defaultBillingDay,
    int? lockTimeoutMinutes,
    bool? biometricEnabled,
    bool? pinEnabled,
    bool? lateFeeEnabled,
    int? lateFeeGraceDays,
    String? lateFeeType,
    double? lateFeeFlatAmount,
    double? lateFeePerDayAmount,
    String? receiptLogoPath,
    String? receiptFooterNote,
    String? receiptSignaturePath,
    int? dailySummaryHour,
    int? dailySummaryMinute,
    int? monthStartDay,
    int? monthStartHour,
    int? monthStartMinute,
    bool? dueTomorrowEnabled,
    bool? autoBackupEnabled,
    int? autoBackupDayOfWeek,
    int? autoBackupHour,
    int? autoBackupMinute,
  }) {
    return AppSettings(
      currency: currency ?? this.currency,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      defaultBillingDay: defaultBillingDay ?? this.defaultBillingDay,
      lockTimeoutMinutes: lockTimeoutMinutes ?? this.lockTimeoutMinutes,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      lateFeeEnabled: lateFeeEnabled ?? this.lateFeeEnabled,
      lateFeeGraceDays: lateFeeGraceDays ?? this.lateFeeGraceDays,
      lateFeeType: lateFeeType ?? this.lateFeeType,
      lateFeeFlatAmount: lateFeeFlatAmount ?? this.lateFeeFlatAmount,
      lateFeePerDayAmount: lateFeePerDayAmount ?? this.lateFeePerDayAmount,
      receiptLogoPath: receiptLogoPath ?? this.receiptLogoPath,
      receiptFooterNote: receiptFooterNote ?? this.receiptFooterNote,
      receiptSignaturePath: receiptSignaturePath ?? this.receiptSignaturePath,
      dailySummaryHour: dailySummaryHour ?? this.dailySummaryHour,
      dailySummaryMinute: dailySummaryMinute ?? this.dailySummaryMinute,
      monthStartDay: monthStartDay ?? this.monthStartDay,
      monthStartHour: monthStartHour ?? this.monthStartHour,
      monthStartMinute: monthStartMinute ?? this.monthStartMinute,
      dueTomorrowEnabled: dueTomorrowEnabled ?? this.dueTomorrowEnabled,
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      autoBackupDayOfWeek: autoBackupDayOfWeek ?? this.autoBackupDayOfWeek,
      autoBackupHour: autoBackupHour ?? this.autoBackupHour,
      autoBackupMinute: autoBackupMinute ?? this.autoBackupMinute,
    );
  }
}

/// Backup metadata.
class BackupInfo {
  final String fileName;
  final DateTime createdAt;
  final int sizeBytes;
  final int studentCount;
  final int invoiceCount;
  final int paymentCount;
  final String version;

  const BackupInfo({
    required this.fileName,
    required this.createdAt,
    required this.sizeBytes,
    required this.studentCount,
    required this.invoiceCount,
    required this.paymentCount,
    required this.version,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '${sizeBytes} B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
