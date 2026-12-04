import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart'
    show AppDatabase;
import '../../onboarding/presentation/providers.dart';
import '../data/settings_repository.dart';
import '../domain/settings_entities.dart';

/// Provider for settings repository.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return SettingsRepository(db);
});

/// Teacher profile provider.
final teacherProfileProvider = FutureProvider<TeacherProfile?>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getTeacherProfile();
});

/// App settings provider.
final appSettingsProvider = FutureProvider<AppSettings>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getAppSettings();
});

/// Late fee config provider.
final lateFeeConfigProvider = FutureProvider<LateFeeConfig>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getLateFeeConfig();
});

/// Receipt customization provider.
final receiptCustomizationProvider = FutureProvider<ReceiptCustomization>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getReceiptCustomization();
});

/// Notification times provider.
final notificationTimesProvider = FutureProvider<NotificationTimes>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getNotificationTimes();
});

/// App lock settings provider.
final appLockSettingsProvider = FutureProvider<AppLockSettings>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getAppLockSettings();
});

/// Available backups provider.
final availableBackupsProvider = FutureProvider<List<BackupInfo>>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.listBackups();
});

/// Available currencies.
const availableCurrencies = [
  CurrencyOption('BDT', '৳', 'Bangladeshi Taka'),
  CurrencyOption('USD', '\$', 'US Dollar'),
  CurrencyOption('INR', '₹', 'Indian Rupee'),
  CurrencyOption('PKR', '₨', 'Pakistani Rupee'),
];

/// Available languages.
const availableLanguages = [
  LanguageOption('en', 'English'),
  LanguageOption('bn', 'বাংলা'),
];

/// Available theme modes.
const availableThemeModes = [
  ThemeModeOption('light', 'Light'),
  ThemeModeOption('dark', 'Dark'),
  ThemeModeOption('system', 'System'),
];

/// Available lock timeouts.
const availableLockTimeouts = [
  LockTimeoutOption(1, '1 minute'),
  LockTimeoutOption(5, '5 minutes'),
  LockTimeoutOption(15, '15 minutes'),
  LockTimeoutOption(30, '30 minutes'),
  LockTimeoutOption(60, '1 hour'),
];

/// Available late fee types.
const availableLateFeeTypes = [
  LateFeeTypeOption('flat', 'Flat amount'),
  LateFeeTypeOption('perDay', 'Per day'),
];

/// Available billing days (1-28).
const availableBillingDays = List.generate(28, (i) => i + 1);

/// Available days of week for backup.
const availableBackupDays = [
  BackupDayOption(1, 'Monday'),
  BackupDayOption(2, 'Tuesday'),
  BackupDayOption(3, 'Wednesday'),
  BackupDayOption(4, 'Thursday'),
  BackupDayOption(5, 'Friday'),
  BackupDayOption(6, 'Saturday'),
  BackupDayOption(7, 'Sunday'),
];

/// Available hours (0-23).
const availableHours = List.generate(24, (i) => i);

/// Available minutes (0, 15, 30, 45).
const availableMinutes = [0, 15, 30, 45];

class CurrencyOption {
  const CurrencyOption(this.code, this.symbol, this.name);
  final String code;
  final String symbol;
  final String name;
}

class LanguageOption {
  const LanguageOption(this.code, this.name);
  final String code;
  final String name;
}

class ThemeModeOption {
  const ThemeModeOption(this.value, this.label);
  final String value;
  final String label;
}

class LockTimeoutOption {
  const LockTimeoutOption(this.minutes, this.label);
  final int minutes;
  final String label;
}

class LateFeeTypeOption {
  const LateFeeTypeOption(this.value, this.label);
  final String value;
  final String label;
}

class BackupDayOption {
  const BackupDayOption(this.day, this.label);
  final int day;
  final String label;
}
