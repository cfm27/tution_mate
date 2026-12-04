import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/cloud_sync_repository.dart'
    show CloudSyncRepository;
import '../data/supabase_service.dart'
    show SupabaseService;
import '../domain/cloud_entities.dart'
    show SyncResult, SyncStatus, CloudSyncConfig, SyncConflict, PaymentGatewayConfig, PaymentTransaction;

/// Provider for cloud sync repository.
final cloudSyncRepositoryProvider = Provider<CloudSyncRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return CloudSyncRepository(db);
});

/// Provider for cloud sync config.
final cloudSyncConfigProvider = StateNotifierProvider<CloudSyncConfigNotifier, CloudSyncConfig>((ref) {
  return CloudSyncConfigNotifier();
});

class CloudSyncConfigNotifier extends StateNotifier<CloudSyncConfig> {
  CloudSyncConfigNotifier() : super(const CloudSyncConfig()) {
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    // Load from local storage or Supabase
    // For now, use defaults
  }

  void setEnabled(bool enabled) {
    state = state.copyWith(enabled: enabled);
    _saveConfig();
  }

  void setAutoSyncEnabled(bool enabled) {
    state = state.copyWith(autoSyncEnabled: enabled);
    _saveConfig();
  }

  void setAutoSyncInterval(int minutes) {
    state = state.copyWith(autoSyncIntervalMinutes: minutes);
    _saveConfig();
  }

  void setSyncOnAppOpen(bool enabled) {
    state = state.copyWith(syncOnAppOpen: enabled);
    _saveConfig();
  }

  void setWifiOnly(bool enabled) {
    state = state.copyWith(wifiOnly: enabled);
    _saveConfig();
  }

  void updateLastSuccessfulSync(DateTime time) {
    state = state.copyWith(lastSuccessfulSync: time);
    _saveConfig();
  }

  void updateLastAttemptedSync(DateTime time) {
    state = state.copyWith(lastAttemptedSync: time);
    _saveConfig();
  }

  void _saveConfig() {
    // Save to local storage
  }
}

/// Sync status notifier.
class SyncStatusNotifier extends StateNotifier<SyncState> {
  SyncStatusNotifier(this._repository) : super(const SyncState());

  final CloudSyncRepository _repository;

  Future<void> performFullSync() async {
    state = state.copyWith(status: SyncStatus.syncing);
    
    final result = await _repository.fullSync();
    
    state = state.copyWith(
      status: result.status,
      lastSyncResult: result,
      lastSyncAt: DateTime.now(),
    );

    if (result.status == SyncStatus.success || result.status == SyncStatus.conflict) {
      // Update last successful sync time
      // Would update config here
    }
  }

  Future<void> checkForConflicts() async {
    // Check for unresolved conflicts
    // Implementation would query Supabase for conflicts
  }
}

/// Sync state.
class SyncState {
  final SyncStatus status;
  final SyncResult? lastSyncResult;
  final DateTime? lastSyncAt;
  final int pendingConflicts;

  const SyncState({
    this.status = SyncStatus.idle,
    this.lastSyncResult,
    this.lastSyncAt,
    this.pendingConflicts = 0,
  });

  SyncState copyWith({
    SyncStatus? status,
    SyncResult? lastSyncResult,
    DateTime? lastSyncAt,
    int? pendingConflicts,
  }) {
    return SyncState(
      status: status ?? this.status,
      lastSyncResult: lastSyncResult ?? this.lastSyncResult,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      pendingConflicts: pendingConflicts ?? this.pendingConflicts,
    );
  }
}

/// Provider for sync status.
final syncStatusProvider = StateNotifierProvider<SyncStatusNotifier, SyncState>((ref) {
  final repo = ref.watch(cloudSyncRepositoryProvider);
  return SyncStatusNotifier(ref.watch(cloudSyncRepositoryProvider));
});

/// Provider for payment gateway configs.
final paymentGatewaysProvider = FutureProvider<List<PaymentGatewayConfig>>((ref) async {
  // Load from Supabase
  return [];
});

/// Provider for payment transactions.
final paymentTransactionsProvider = FutureProvider.family<List<PaymentTransaction>, String>((ref, paymentId) async {
  // Load from Supabase
  return [];
});
