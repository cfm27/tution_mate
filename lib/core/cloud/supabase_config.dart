// Supabase configuration
// Replace these with your actual Supabase project credentials
// Get them from: https://supabase.com/dashboard/project/_/settings/api

class SupabaseConfig {
  static const String supabaseUrl = 'https://your-project.supabase.co';
  static const String supabaseAnonKey = 'your-anon-key';

  // Table names in Supabase (should match local Drift tables)
  static const String teacherProfiles = 'teacher_profiles';
  static const String students = 'students';
  static const String batches = 'batches';
  static const String studentBatches = 'student_batches';
  static const String feePlans = 'fee_plans';
  static const String invoices = 'invoices';
  static const String payments = 'payments';
  static const String attendances = 'attendances';
  static const String expenses = 'expenses';
  static const String remindersLog = 'reminders_log';
  static const String appSettings = 'app_settings';
  static const String lateFeeConfigs = 'late_fee_configs';
  static const String reminderTemplates = 'reminder_templates';
  static const String advancePayments = 'advance_payments';
  static const String syncConflicts = 'sync_conflicts';

  // Guardian portal tables
  static const String guardians = 'guardians';
  static const String guardianStudents = 'guardian_students';

  // Payment gateway tables
  static const String paymentGateways = 'payment_gateways';
  static const String paymentTransactions = 'payment_transactions';
}
