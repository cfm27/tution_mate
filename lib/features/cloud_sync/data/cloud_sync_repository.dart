import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/cloud/supabase_config.dart';
import '../../../../core/database/app_database.dart';
import '../domain/cloud_entities.dart';
import 'supabase_service.dart';

/// Repository for cloud sync operations.
class CloudSyncRepository {
  CloudSyncRepository(this._db);

  final AppDatabase _db;
  final SupabaseService _supabase = SupabaseService.instance;

  // Table mapping from local Drift tables to Supabase tables
  static const Map<String, String> _tableMapping = {
    'teacher_profiles': SupabaseConfig.teacherProfiles,
    'students': SupabaseConfig.students,
    'batches': SupabaseConfig.batches,
    'student_batches': SupabaseConfig.studentBatches,
    'fee_plans': SupabaseConfig.feePlans,
    'invoices': SupabaseConfig.invoices,
    'payments': SupabaseConfig.payments,
    'attendances': SupabaseConfig.attendances,
    'expenses': SupabaseConfig.expenses,
    'reminders_log': SupabaseConfig.remindersLog,
    'app_settings': SupabaseConfig.appSettings,
    'late_fee_configs': SupabaseConfig.lateFeeConfigs,
    'reminder_templates': SupabaseConfig.reminderTemplates,
    'advance_payments': SupabaseConfig.advancePayments,
  };

  /// Full sync: push local changes, pull remote changes, resolve conflicts.
  Future<SyncResult> fullSync() async {
    if (!_supabase.isInitialized) {
      return SyncResult.error('Supabase not initialized');
    }

    if (!_supabase.isAuthenticated) {
      return SyncResult.error('Not authenticated');
    }

    int totalSynced = 0;
    int totalConflicts = 0;

    try {
      // 1. Push local changes to Supabase
      final pushResult = await _pushLocalChanges();
      totalSynced += pushResult.recordsSynced;
      totalConflicts += pushResult.conflictsDetected;

      // 2. Pull remote changes from Supabase
      final pullResult = await _pullRemoteChanges();
      totalSynced += pullResult.recordsSynced;
      totalConflicts += pullResult.conflictsDetected;

      return SyncResult.success(
        recordsSynced: totalSynced,
        conflictsDetected: totalConflicts,
      );
    } catch (e) {
      return SyncResult.error(e.toString());
    }
  }

  /// Push local changes to Supabase.
  Future<SyncResult> _pushLocalChanges() async {
    int synced = 0;
    int conflicts = 0;

    for (final entry in _tableMapping.entries) {
      final localTable = entry.key;
      final remoteTable = entry.value;

      // Get local records that have been modified since last sync
      // For simplicity, we'll sync all non-deleted records
      // In production, you'd track a 'synced_at' timestamp
      final localRecords = await _getLocalRecords(localTable);
      
      for (final record in localRecords) {
        try {
          await _supabase.upsert(entry.value, _prepareForSupabase(record, localTable));
          synced++;
        } on PostgrestException catch (e) {
          if (e.code == '23505') { // Unique violation - conflict
            await _logConflict(entry.value, record);
            conflicts++;
          } else {
            rethrow;
          }
        }
      }
    }

    return SyncResult.success(recordsSynced: synced, conflictsDetected: conflicts);
  }

  /// Pull remote changes from Supabase.
  Future<SyncResult> _pullRemoteChanges() async {
    int synced = 0;
    int conflicts = 0;

    for (final entry in _tableMapping.entries) {
      final localTable = entry.key;
      final remoteTable = entry.value;

      try {
        // Get remote records
        final remoteRecords = await _supabase.select(remoteTable);
        
        for (final remoteRecord in remoteRecords) {
          // Check if local record exists
          final localRecord = await _getLocalRecordById(localTable, remoteRecord['id']);
          
          if (localRecord == null) {
            // New record from remote - insert
            await _insertLocalRecord(localTable, remoteRecord);
            synced++;
          } else {
            // Check for conflicts (last-write-wins based on updated_at)
            final localUpdated = localRecord['updated_at'] as DateTime?;
            final remoteUpdated = DateTime.tryParse(remoteRecord['updated_at'] as String? ?? '');
            
            if (remoteUpdated != null && 
                (localUpdated == null || remoteUpdated.isAfter(localUpdated!))) {
              // Remote is newer - update local
              await _updateLocalRecord(localTable, remoteRecord);
              synced++;
            } else if (localUpdated != null && 
                remoteUpdated != null && 
                localUpdated.isAfter(remoteUpdated)) {
              // Local is newer - will be pushed in next push
              // But log as potential conflict for review
              await _logPotentialConflict(remoteRecord, localRecord);
              conflicts++;
            }
          }
        }
      } catch (e) {
        // Log error but continue with other tables
        print('Error pulling $remoteTable: $e');
      }
    }

    return SyncResult.success(recordsSynced: synced, conflictsDetected: conflicts);
  }

  // ── Conflict Resolution ────────────────────────────────────────

  /// Log a sync conflict.
  Future<void> _logConflict(String table, Map<String, dynamic> localRecord) async {
    await _supabase.insert(SupabaseConfig.syncConflicts, {
      'id': SupabaseService.instance.client.auth.currentUser?.id ?? 'unknown',
      'table_name': table,
      'record_id': localRecord['id'],
      'local_data': localRecord,
      'remote_data': {}, // Would be fetched from remote
      'created_at': DateTime.now().toIso8601String(),
      'resolved_by': null,
      'resolved_data': null,
      'resolved_at': null,
    });
  }

  /// Log a potential conflict (local newer than remote).
  Future<void> _logPotentialConflict(
    Map<String, dynamic> remoteRecord,
    Map<String, dynamic> localRecord,
  ) async {
    await _supabase.insert(SupabaseConfig.syncConflicts, {
      'id': SupabaseService.instance.client.auth.currentUser?.id ?? 'unknown',
      'table_name': _getTableName(remoteRecord),
      'record_id': remoteRecord['id'],
      'local_data': localRecord,
      'remote_data': remoteRecord,
      'created_at': DateTime.now().toIso8601String(),
      'resolved_by': null,
      'resolved_data': null,
      'resolved_at': null,
    });
  }

  // ── Helper Methods ─────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> _getLocalRecords(String localTable) async {
    // This would query the local Drift database
    // Implementation depends on the specific table
    switch (localTable) {
      case 'teacher_profiles':
        return (await _db.select(_db.teacherProfiles).get())
            .map((r) => _recordToMap(r)).toList();
      case 'students':
        return (await (_db.select(_db.students)..where((s) => s.isDeleted.equals(false))).get())
            .map((r) => _recordToMap(r)).toList();
      // Add other tables as needed
      default:
        return [];
    }
  }

  Future<Map<String, dynamic>?> _getLocalRecordById(String localTable, String id) async {
    switch (localTable) {
      case 'teacher_profiles':
        return (await (_db.select(_db.teacherProfiles)..where((t) => t.id.equals(id))).getSingleOrNull())
            ?.let((r) => _recordToMap(r));
      case 'students':
        return (await (_db.select(_db.students)..where((s) => s.id.equals(id))).getSingleOrNull())
            ?.let((r) => _recordToMap(r));
      // Add other tables
      default:
        return null;
    }
  }

  Future<void> _insertLocalRecord(String localTable, Map<String, dynamic> remoteRecord) async {
    // Convert remote record to local format and insert
    final localRecord = _remoteToLocal(localTable, remoteRecord);
    
    switch (localTable) {
      case 'teacher_profiles':
        await _db.into(_db.teacherProfiles).insert(TeacherProfilesCompanion(
          id: Value(localRecord['id']),
          name: Value(localRecord['name']),
          phone: Value(localRecord['phone']),
          instituteName: Value(localRecord['institute_name']),
          logoPath: Value(localRecord['logo_path']),
          currency: Value(localRecord['currency']),
          language: Value(localRecord['language']),
          createdAt: Value(localRecord['created_at']),
          updatedAt: Value(localRecord['updated_at']),
          isDeleted: Value(localRecord['is_deleted'] ?? false),
        ));
        break;
      // Add other tables
    }
  }

  Future<void> _updateLocalRecord(String localTable, Map<String, dynamic> remoteRecord) async {
    final localRecord = _remoteToLocal(localTable, remoteRecord);
    
    switch (localTable) {
      case 'teacher_profiles':
        await _db.update(_db.teacherProfiles).replace(TeacherProfilesCompanion(
          id: Value(localRecord['id']),
          name: Value(localRecord['name']),
          phone: Value(localRecord['phone']),
          instituteName: Value(localRecord['institute_name']),
          logoPath: Value(localRecord['logo_path']),
          currency: Value(localRecord['currency']),
          language: Value(localRecord['language']),
          createdAt: Value(localRecord['created_at']),
          updatedAt: Value(localRecord['updated_at']),
          isDeleted: Value(localRecord['is_deleted'] ?? false),
        ));
        break;
      // Add other tables
    }
  }

  Map<String, dynamic> _prepareForSupabase(Map<String, dynamic> record, String localTable) {
    // Convert local field names to Supabase field names
    final map = Map<String, dynamic>.from(record);
    
    // Ensure ID is present
    if (!map.containsKey('id') || map['id'] == null) {
      map['id'] = SupabaseService.instance.client.auth.currentUser?.id ?? 'unknown';
    }
    
    // Add sync metadata
    map['synced_at'] = DateTime.now().toIso8601String();
    
    return map;
  }

  Map<String, dynamic> _remoteToLocal(String localTable, Map<String, dynamic> remote) {
    // Convert Supabase field names to local field names
    // This is a simplified version - in production you'd have a proper mapping
    return Map<String, dynamic>.from(remote);
  }

  Map<String, dynamic> _recordToMap(dynamic record) {
    // Convert Drift record to Map
    // This is a simplified version
    return record.toJson() as Map<String, dynamic>;
  }

  String _getTableName(Map<String, dynamic> record) {
    // Determine table name from record
    // Simplified
    return 'unknown';
  }

  extension Let<T> on T {
    R let<R>(R Function(T) f) => f(this);
  }
}
