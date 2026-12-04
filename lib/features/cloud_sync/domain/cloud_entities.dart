import 'package:equatable/equatable.dart';

/// Represents a sync conflict between local and remote data.
class SyncConflict extends Equatable {
  final String id;
  final String tableName;
  final String recordId;
  final Map<String, dynamic> localData;
  final Map<String, dynamic> remoteData;
  final DateTime createdAt;
  final String? resolvedBy; // 'local', 'remote', 'manual'
  final Map<String, dynamic>? resolvedData;
  final DateTime? resolvedAt;

  const SyncConflict({
    required this.id,
    required this.tableName,
    required this.recordId,
    required this.localData,
    required this.remoteData,
    required this.createdAt,
    this.resolvedBy,
    this.resolvedData,
    this.resolvedAt,
  });

  @override
  List<Object?> get props => [
        id, tableName, recordId, localData, remoteData, createdAt, resolvedBy, resolvedData, resolvedAt,
      ];

  /// Check if this conflict has been resolved.
  bool get isResolved => resolvedBy != null;
}

/// Status of the cloud sync.
enum SyncStatus {
  idle,
  syncing,
  success,
  error,
  conflict,
  offline,
}

/// Result of a sync operation.
class SyncResult extends Equatable {
  final SyncStatus status;
  final int recordsSynced;
  final int conflictsDetected;
  final String? errorMessage;
  final DateTime completedAt;

  const SyncResult({
    required this.status,
    required this.recordsSynced,
    required this.conflictsDetected,
    this.errorMessage,
    required this.completedAt,
  });

  @override
  List<Object?> get props => [status, recordsSynced, conflictsDetected, errorMessage, completedAt];

  factory SyncResult.success({required int recordsSynced, required int conflictsDetected}) {
    return SyncResult(
      status: conflictsDetected > 0 ? SyncStatus.conflict : SyncStatus.success,
      recordsSynced: recordsSynced,
      conflictsDetected: conflictsDetected,
      completedAt: DateTime.now(),
    );
  }

  factory SyncResult.error(String message) {
    return SyncResult(
      status: SyncStatus.error,
      recordsSynced: 0,
      conflictsDetected: 0,
      errorMessage: message,
      completedAt: DateTime.now(),
    );
  }
}

/// Cloud sync configuration.
class CloudSyncConfig extends Equatable {
  final bool enabled;
  final bool autoSyncEnabled;
  final int autoSyncIntervalMinutes; // 15, 30, 60, 120, 1440 (daily)
  final bool syncOnAppOpen;
  final bool syncOnNetworkChange;
  final bool wifiOnly;
  final DateTime? lastSuccessfulSync;
  final DateTime? lastAttemptedSync;

  const CloudSyncConfig({
    this.enabled = false,
    this.autoSyncEnabled = false,
    this.autoSyncIntervalMinutes = 60,
    this.syncOnAppOpen = true,
    this.syncOnNetworkChange = true,
    this.wifiOnly = false,
    this.lastSuccessfulSync,
    this.lastAttemptedSync,
  });

  @override
  List<Object?> get props => [
        enabled, autoSyncEnabled, autoSyncIntervalMinutes, syncOnAppOpen,
        syncOnNetworkChange, wifiOnly, lastSuccessfulSync, lastAttemptedSync,
      ];

  CloudSyncConfig copyWith({
    bool? enabled,
    bool? autoSyncEnabled,
    int? autoSyncIntervalMinutes,
    bool? syncOnAppOpen,
    bool? syncOnNetworkChange,
    bool? wifiOnly,
    DateTime? lastSuccessfulSync,
    DateTime? lastAttemptedSync,
  }) {
    return CloudSyncConfig(
      enabled: enabled ?? this.enabled,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      autoSyncIntervalMinutes: autoSyncIntervalMinutes ?? this.autoSyncIntervalMinutes,
      syncOnAppOpen: syncOnAppOpen ?? this.syncOnAppOpen,
      syncOnNetworkChange: syncOnNetworkChange ?? this.syncOnNetworkChange,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      lastSuccessfulSync: lastSuccessfulSync ?? this.lastSuccessfulSync,
      lastAttemptedSync: lastAttemptedSync ?? this.lastAttemptedSync,
    );
  }
}

/// Guardian portal access info.
class GuardianPortalAccess extends Equatable {
  final String guardianId;
  final String guardianName;
  final String phone;
  final String email;
  final List<String> studentIds; // Students this guardian can access
  final String accessToken; // For portal login
  final DateTime expiresAt;
  final bool isActive;

  const GuardianPortalAccess({
    required this.guardianId,
    required this.guardianName,
    required this.phone,
    required this.email,
    required this.studentIds,
    required this.accessToken,
    required this.expiresAt,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [guardianId, guardianName, phone, email, studentIds, accessToken, expiresAt, isActive];
}

/// Payment gateway configuration.
class PaymentGatewayConfig extends Equatable {
  final String id;
  final String name; // 'bKash', 'Nagad', 'Bank'
  final String merchantId;
  final String apiKey;
  final String apiSecret;
  final bool isActive;
  final bool isTestMode;
  final Map<String, dynamic> config; // Additional gateway-specific config

  const PaymentGatewayConfig({
    required this.id,
    required this.name,
    required this.merchantId,
    required this.apiKey,
    required this.apiSecret,
    this.isActive = false,
    this.isTestMode = true,
    this.config = const {},
  });

  @override
  List<Object?> get props => [id, name, merchantId, apiKey, apiSecret, isActive, isTestMode, config];
}

/// Payment transaction record.
class PaymentTransaction extends Equatable {
  final String id;
  final String paymentId; // Local payment ID
  final String gatewayId; // Payment gateway used
  final String externalTransactionId; // Gateway's transaction ID
  final double amount;
  final String currency;
  final String status; // pending, completed, failed, refunded
  final String? callbackUrl;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime? completedAt;

  const PaymentTransaction({
    required this.id,
    required this.paymentId,
    required this.gatewayId,
    required this.externalTransactionId,
    required this.amount,
    required this.currency,
    required this.status,
    this.callbackUrl,
    this.metadata = const {},
    required this.createdAt,
    this.completedAt,
  });

  @override
  List<Object?> get props => [id, paymentId, gatewayId, externalTransactionId, amount, currency, status, callbackUrl, metadata, createdAt, completedAt];
}
