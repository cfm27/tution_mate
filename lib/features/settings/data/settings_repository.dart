import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/settings_entities.dart';

/// Repository for settings management.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  // ── Teacher Profile ──────────────────────────────────────────────

  Future<TeacherProfile?> getTeacherProfile() async {
    final row = await (_db.select(_db.teacherProfiles)
          ..where((t) => t.isDeleted.equals(false)))
        .getSingleOrNull();
    if (row == null) return null;
    return TeacherProfile(
      id: row.id,
      name: row.name,
      phone: row.phone,
      instituteName: row.instituteName,
      logoPath: row.logoPath,
      currency: row.currency,
      language: row.language,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Future<void> updateTeacherProfile(TeacherProfile profile) async {
    await _db.update(_db.teacherProfiles).replace(
          TeacherProfilesCompanion(
            id: Value(profile.id),
            name: Value(profile.name),
            phone: Value(profile.phone),
            instituteName: Value(profile.instituteName),
            logoPath: Value(profile.logoPath),
            currency: Value(profile.currency),
            language: Value(profile.language),
            createdAt: Value(profile.createdAt),
            updatedAt: Value(DateTime.now()),
            isDeleted: const Value(false),
          ),
        );
  }

  Future<void> updateProfileField(String field, dynamic value) async {
    final profile = await getTeacherProfile();
    if (profile == null) return;

    TeacherProfile updated;
    switch (field) {
      case 'name':
        updated = profile.copyWith(name: value);
        break;
      case 'phone':
        updated = profile.copyWith(phone: value);
        break;
      case 'instituteName':
        updated = profile.copyWith(instituteName: value);
        break;
      case 'logoPath':
        updated = profile.copyWith(logoPath: value);
        break;
      case 'currency':
        updated = profile.copyWith(currency: value);
        break;
      case 'language':
        updated = profile.copyWith(language: value);
        break;
      default:
        return;
    }
    await updateTeacherProfile(updated);
  }

  // ── App Settings (stored in secure storage / preferences) ────────

  /// In a real app, these would use flutter_secure_storage or shared_preferences.
  /// For simplicity, we'll store some in the database and some in memory.
  static AppSettings? _cachedSettings;

  Future<AppSettings> getAppSettings() async {
    if (_cachedSettings != null) return _cachedSettings!;
    _cachedSettings = const AppSettings();
    return _cachedSettings!;
  }

  Future<void> updateAppSettings(AppSettings settings) async {
    _cachedSettings = settings;
    // In production, persist to secure storage
  }

  // ── Late Fee Config (stored in DB) ───────────────────────────────

  Future<LateFeeConfig> getLateFeeConfig() async {
    final rows = await _db.select(_db.lateFeeConfigs).get();
    if (rows.isEmpty) {
      return const LateFeeConfig();
    }
    final row = rows.first;
    return LateFeeConfig(
      enabled: row.enabled,
      graceDays: row.graceDays,
      lateFeeType: row.lateFeeType,
      flatAmount: row.flatAmount,
      perDayAmount: row.perDayAmount,
    );
  }

  Future<void> updateLateFeeConfig(LateFeeConfig config) async {
    final rows = await _db.select(_db.lateFeeConfigs).get();
    if (rows.isEmpty) {
      await _db.into(_db.lateFeeConfigs).insert(
            LateFeeConfigsCompanion.insert(
              id: Value(_uuid.v4()),
              enabled: Value(config.enabled),
              graceDays: Value(config.graceDays),
              lateFeeType: Value(config.lateFeeType),
              flatAmount: Value(config.flatAmount),
              perDayAmount: Value(config.perDayAmount),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
          );
    } else {
      await _db.update(_db.lateFeeConfigs).replace(
            LateFeeConfigsCompanion(
              id: Value(rows.first.id),
              enabled: Value(config.enabled),
              graceDays: Value(config.graceDays),
              lateFeeType: Value(config.lateFeeType),
              flatAmount: Value(config.flatAmount),
              perDayAmount: Value(config.perDayAmount),
              createdAt: Value(rows.first.createdAt),
              updatedAt: Value(DateTime.now()),
            ),
          );
    }
  }

  // ── Receipt Customization ────────────────────────────────────────

  Future<ReceiptCustomization> getReceiptCustomization() async {
    final profile = await getTeacherProfile();
    if (profile == null) return const ReceiptCustomization();
    return ReceiptCustomization(
      logoPath: profile.logoPath,
      footerNote: '', // would be stored separately
      signaturePath: '', // would be stored separately
    );
  }

  Future<void> updateReceiptCustomization(ReceiptCustomization customization) async {
    final profile = await getTeacherProfile();
    if (profile == null) return;
    await updateTeacherProfile(profile.copyWith(
      logoPath: customization.logoPath,
    ));
    // Footer note and signature would be stored separately
  }

  // ── Notification Times ───────────────────────────────────────────

  Future<NotificationTimes> getNotificationTimes() async {
    // Stored in settings cache
    return const NotificationTimes(
      dailySummaryHour: 9,
      dailySummaryMinute: 0,
      monthStartDay: 1,
      monthStartHour: 9,
      monthStartMinute: 0,
      dueTomorrowEnabled: true,
    );
  }

  Future<void> updateNotificationTimes(NotificationTimes times) async {
    // Update in settings cache
  }

  // ── App Lock Settings ────────────────────────────────────────────

  Future<AppLockSettings> getAppLockSettings() async {
    return const AppLockSettings(
      lockTimeoutMinutes: 1,
      biometricEnabled: false,
      pinEnabled: false,
    );
  }

  Future<void> updateAppLockSettings(AppLockSettings settings) async {
    // Update in settings cache
  }

  // ── Backup & Restore ─────────────────────────────────────────────

  /// Create an encrypted backup of the database and images.
  Future<File> createBackup(String password) async {
    final dir = await getApplicationDocumentsDirectory();
    final dbFile = File('${dir.path}/tuition_mate.db');
    
    if (!await dbFile.exists()) {
      throw Exception('Database not found');
    }

    // Read database bytes
    final dbBytes = await dbFile.readAsBytes();
    
    // Get image files
    final imagesDir = Directory('${dir.path}/images');
    List<int> imageBytes = [];
    if (await imagesDir.exists()) {
      final imageFiles = imagesDir.listSync(recursive: true).whereType<File>().toList();
      for (final img in imageFiles) {
        imageBytes.addAll(await img.readAsBytes());
      }
    }

    // Combine data (in production, use proper archive format)
    final backupData = {
      'version': '1.0.0',
      'timestamp': DateTime.now().toIso8601String(),
      'database': base64Encode(dbBytes),
      'images': base64Encode(imageBytes),
    };
    final jsonString = jsonEncode(backupData);
    final bytes = utf8.encode(jsonString);

    // Encrypt
    final key = _deriveKey(password);
    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final encrypted = encrypter.encryptBytes(bytes, iv: encrypt.IV.fromLength(16));

    // Save backup file
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final backupDir = Directory('${dir.path}/backups');
    if (!await backupDir.exists()) await backupDir.create(recursive: true);
    
    final backupFile = File('${backupDir.path}/tuition_mate_backup_${timestamp}.tmbak');
    await backupFile.writeAsBytes(encrypted.bytes);

    return backupFile;
  }

  /// Restore from an encrypted backup file.
  Future<void> restoreBackup(File backupFile, String password) async {
    final dir = await getApplicationDocumentsDirectory();
    final dbFile = File('${dir.path}/tuition_mate.db');

    // Read and decrypt
    final encryptedBytes = await backupFile.readAsBytes();
    final key = _deriveKey(password);
    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    
    try {
      final decrypted = encrypter.decryptBytes(
        encrypt.Encrypted(encryptedBytes),
        iv: encrypt.IV.fromLength(16),
      );
      
      final jsonString = utf8.decode(decrypted);
      final backupData = jsonDecode(jsonString) as Map<String, dynamic>;
      
      // Verify version
      final version = backupData['version'] as String?;
      if (version != '1.0.0') {
        throw Exception('Unsupported backup version: $version');
      }

      // Restore database
      final dbBase64 = backupData['database'] as String?;
      if (dbBase64 != null) {
        final dbBytes = base64Decode(dbBase64);
        await dbFile.writeAsBytes(dbBytes);
      }

      // Restore images
      final imagesBase64 = backupData['images'] as String?;
      if (imagesBase64 != null) {
        final imagesDir = Directory('${dir.path}/images');
        if (!await imagesDir.exists()) await imagesDir.create(recursive: true);
        final imageBytes = base64Decode(imagesBase64);
        // In production, extract individual image files
        // For now, we just note they exist
      }

    } catch (e) {
      throw Exception('Failed to restore backup: $e');
    }
  }

  /// List available backup files.
  Future<List<BackupInfo>> listBackups() async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory('${dir.path}/backups');
    
    if (!await backupDir.exists()) return [];

    final files = backupDir.listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.tmbak'))
        .toList();

    final backups = <BackupInfo>[];
    for (final file in files) {
      final stat = await file.stat();
      backups.add(BackupInfo(
        fileName: file.path.split('/').last,
        createdAt: stat.modified,
        sizeBytes: stat.size,
        studentCount: 0, // Would read from backup metadata
        invoiceCount: 0,
        paymentCount: 0,
        version: '1.0.0',
      ));
    }

    backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return backups;
  }

  /// Delete a backup file.
  Future<void> deleteBackup(String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    final backupFile = File('${dir.path}/backups/$fileName');
    if (await backupFile.exists()) {
      await backupFile.delete();
    }
  }

  /// Share a backup file.
  Future<void> shareBackup(File backupFile) async {
    await Share.shareXFiles(
      [XFile(backupFile.path)],
      subject: 'Tuition Mate Backup',
      text: 'Encrypted backup file for Tuition Mate',
    );
  }

  // ── Import/Export CSV ────────────────────────────────────────────

  /// Export students to CSV.
  Future<File> exportStudentsCsv() async {
    final students = await _db.select(_db.students)
      ..where((s) => s.isDeleted.equals(false));
    final rows = await students.get();

    final buffer = StringBuffer();
    buffer.writeln('id,name,guardian_name,guardian_phone,student_phone,address,school,class_level,joined_on,status,monthly_fee_override');
    
    for (final s in rows) {
      buffer.writeln([
        s.id,
        s.name,
        s.guardianName ?? '',
        s.guardianPhone ?? '',
        s.studentPhone ?? '',
        s.address ?? '',
        s.school ?? '',
        s.classLevel ?? '',
        s.joinedOn?.toIso8601String() ?? '',
        s.status,
        s.monthlyFeeOverride?.toString() ?? '',
      ].map((e) => '"$e"').join(','));
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/students_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv');
    await file.writeAsString(buffer.toString());
    return file;
  }

  /// Import students from CSV.
  Future<ImportResult> importStudentsCsv(File file) async {
    final content = await file.readAsString();
    final lines = content.split('\n').where((l) => l.trim().isNotEmpty).toList();
    
    if (lines.isEmpty) {
      return ImportResult(success: false, message: 'Empty file', imported: 0, errors: 0);
    }

    // Skip header
    final dataLines = lines.skip(1).toList();
    int imported = 0;
    int errors = 0;

    for (final line in dataLines) {
      try {
        // Simple CSV parse (in production, use proper CSV parser)
        final fields = _parseCsvLine(line);
        if (fields.length < 11) continue;

        final studentId = _uuid.v4();
        await _db.into(_db.students).insert(
              StudentsCompanion.insert(
                id: Value(studentId),
                name: Value(fields[1]),
                guardianName: Value(fields[2].isEmpty ? null : fields[2]),
                guardianPhone: Value(fields[3].isEmpty ? null : fields[3]),
                studentPhone: Value(fields[4].isEmpty ? null : fields[4]),
                address: Value(fields[5].isEmpty ? null : fields[5]),
                school: Value(fields[6].isEmpty ? null : fields[6]),
                classLevel: Value(fields[7].isEmpty ? null : fields[7]),
                joinedOn: fields[8].isEmpty ? const Value(null) : Value(DateTime.parse(fields[8])),
                status: Value(fields[9]),
                monthlyFeeOverride: fields[10].isEmpty ? const Value(null) : Value(double.tryParse(fields[10]) ?? 0),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ),
            );
        imported++;
      } catch (e) {
        errors++;
      }
    }

    return ImportResult(success: errors == 0, message: 'Imported $imported students, $errors errors', imported: imported, errors: errors);
  }

  /// Export payments to CSV.
  Future<File> exportPaymentsCsv() async {
    final payments = await _db.select(_db.payments)
      ..where((p) => p.status.equals('normal'))
      ..orderBy([(p) => OrderingTerm((p) => paidOn, OrderingTerm.desc)]);
    final rows = await payments.get();

    final buffer = StringBuffer();
    buffer.writeln('id,student_id,invoice_id,amount,method,reference_no,paid_on,note,receipt_no');

    for (final p in rows) {
      buffer.writeln([
        p.id,
        p.studentId,
        p.invoiceId ?? '',
        p.amount.toStringAsFixed(2),
        p.method,
        p.referenceNo ?? '',
        p.paidOn.toIso8601String(),
        p.note ?? '',
        p.receiptNo ?? '',
      ].map((e) => '"$e"').join(','));
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/payments_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv');
    await file.writeAsString(buffer.toString());
    return file;
  }

  /// Import payments from CSV.
  Future<ImportResult> importPaymentsCsv(File file) async {
    final content = await file.readAsString();
    final lines = content.split('\n').where((l) => l.trim().isNotEmpty).toList();
    
    if (lines.isEmpty) {
      return ImportResult(success: false, message: 'Empty file', imported: 0, errors: 0);
    }

    final dataLines = lines.skip(1).toList();
    int imported = 0;
    int errors = 0;

    for (final line in dataLines) {
      try {
        final fields = _parseCsvLine(line);
        if (fields.length < 9) continue;

        final paymentId = _uuid.v4();
        await _db.into(_db.payments).insert(
              PaymentsCompanion.insert(
                id: Value(paymentId),
                invoiceId: fields[2].isEmpty ? const Value(null) : Value(fields[2]),
                studentId: Value(fields[1]),
                amount: Value(double.parse(fields[3])),
                method: Value(fields[4]),
                referenceNo: fields[5].isEmpty ? const Value(null) : Value(fields[5]),
                paidOn: Value(DateTime.parse(fields[6])),
                note: fields[7].isEmpty ? const Value(null) : Value(fields[7]),
                receiptNo: fields[8].isEmpty ? const Value(null) : Value(fields[8]),
                status: const Value('normal'),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ),
            );
        imported++;
      } catch (e) {
        errors++;
      }
    }

    return ImportResult(success: errors == 0, message: 'Imported $imported payments, $errors errors', imported: imported, errors: errors);
  }

  List<String> _parseCsvLine(String line) {
    final result = <String>[];
    var current = '';
    var inQuotes = false;
    
    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          current += '"';
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        result.add(current);
        current = '';
      } else {
        current += char;
      }
    }
    result.add(current);
    return result;
  }

  // ── Helpers ──────────────────────────────────────────────────────

  encrypt.Key _deriveKey(String password) {
    final keyBytes = sha256.convert(utf8.encode(password)).bytes;
    return encrypt.Key(Uint8List.fromList(keyBytes));
  }
}

/// Receipt customization.
class ReceiptCustomization {
  final String? logoPath;
  final String? footerNote;
  final String? signaturePath;

  const ReceiptCustomization({
    this.logoPath,
    this.footerNote,
    this.signaturePath,
  });
}

/// Notification times.
class NotificationTimes {
  final int dailySummaryHour;
  final int dailySummaryMinute;
  final int monthStartDay;
  final int monthStartHour;
  final int monthStartMinute;
  final bool dueTomorrowEnabled;

  const NotificationTimes({
    this.dailySummaryHour = 9,
    this.dailySummaryMinute = 0,
    this.monthStartDay = 1,
    this.monthStartHour = 9,
    this.monthStartMinute = 0,
    this.dueTomorrowEnabled = true,
  });
}

/// App lock settings.
class AppLockSettings {
  final int lockTimeoutMinutes;
  final bool biometricEnabled;
  final bool pinEnabled;

  const AppLockSettings({
    this.lockTimeoutMinutes = 1,
    this.biometricEnabled = false,
    this.pinEnabled = false,
  });
}

/// Import result.
class ImportResult {
  final bool success;
  final String message;
  final int imported;
  final int errors;

  const ImportResult({
    required this.success,
    required this.message,
    required this.imported,
    required this.errors,
  });
}
