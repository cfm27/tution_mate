import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import 'sync_providers.dart';

/// Sync status indicator widget - shows in app bar or as floating button.
class SyncStatusIndicator extends ConsumerWidget {
  const SyncStatusIndicator({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncStatusProvider);
    final config = ref.watch(cloudSyncConfigProvider);
    final isAuthenticated = ref.watch(isAuthenticatedProvider);

    if (!isAuthenticated || !config.enabled) {
      return const SizedBox.shrink();
    }

    final status = syncState.status;
    final lastSync = syncState.lastSyncAt;
    final conflicts = syncState.pendingConflicts;

    Color statusColor;
    IconData statusIcon;
    String tooltip;

    switch (syncState.status) {
      case SyncStatus.syncing:
        statusColor = AppColors.primary;
        statusIcon = Icons.sync;
        tooltip = 'Syncing...';
        break;
      case SyncStatus.success:
        statusColor = AppColors.success;
        statusIcon = Icons.cloud_done;
        tooltip = 'Synced';
        break;
      case SyncStatus.conflict:
        statusColor = AppColors.warning;
        statusIcon = Icons.cloud_off;
        tooltip = 'Conflicts detected';
        break;
      case SyncStatus.error:
        statusColor = AppColors.danger;
        statusIcon = Icons.cloud_off;
        tooltip = 'Sync failed';
        break;
      case SyncStatus.offline:
        statusColor = AppColors.mutedText;
        statusIcon = Icons.cloud_off;
        tooltip = 'Offline';
        break;
      default:
        statusColor = AppColors.mutedText;
        statusIcon = Icons.cloud_queue;
        tooltip = 'Not synced';
    }

    Widget indicator = AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey(syncState.status),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 12,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: statusColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            status == SyncStatus.syncing
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: statusColor,
                    ),
                  )
                : Icon(statusIcon, size: 16, color: statusColor),
            if (!compact) ...[
              const SizedBox(width: 8),
              Text(
                _statusText(syncState.status),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (compact) {
      return Tooltip(
        message: tooltip,
        child: indicator,
      );
    }

    return Tooltip(
      message: '$tooltip${lastSync != null ? '\nLast sync: ${_formatTime(lastSync)}' : ''}${syncState.pendingConflicts > 0 ? '\nConflicts: ${syncState.pendingConflicts}' : ''}',
      child: InkWell(
        onTap: () => _showSyncDetails(syncState),
        borderRadius: BorderRadius.circular(20),
        child: indicator,
      ),
    );
  }

  String _statusText(SyncStatus status) {
    switch (status) {
      case SyncStatus.idle:
        return 'Not synced';
      case SyncStatus.syncing:
        return 'Syncing...';
      case SyncStatus.success:
        return 'Synced';
      case SyncStatus.conflict:
        return 'Conflicts';
      case SyncStatus.error:
        return 'Error';
      case SyncStatus.offline:
        return 'Offline';
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  void _showSyncDetails(SyncState state) {
    // Could show a bottom sheet with details
  }
}

/// Full sync status screen.
class SyncStatusScreen extends ConsumerWidget {
  const SyncStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncStatusProvider);
    final config = ref.watch(cloudSyncConfigProvider);
    final isAuthenticated = ref.watch(isAuthenticatedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloud Sync'),
        actions: [
          if (ref.watch(isAuthenticatedProvider))
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => context.go('/settings/cloud'),
            ),
        ],
      ),
      body: !ref.watch(isAuthenticatedProvider)
          ? _NotSignedInView()
          : !config.enabled
              ? _SyncDisabledView()
              : _SyncEnabledView(),
    );
  }
}

class _NotSignedInView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off, size: 80, color: AppColors.mutedText),
            const SizedBox(height: 24),
            Text(
              'Sign in to enable cloud sync',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Sign in with email or phone to sync your data across devices and enable guardian portal.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _goToAuth(),
              icon: const Icon(Icons.cloud_sync),
              label: const Text('Sign In to Cloud'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _goToAuth() {
    // Navigate to cloud auth screen
  }
}

class _SyncDisabledView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_queue, size: 80, color: AppColors.mutedText),
            const SizedBox(height: 24),
            Text(
              'Cloud Sync is Disabled',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Enable cloud sync to backup your data and sync across devices.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/settings/cloud'),
              icon: const Icon(Icons.settings),
              label: const Text('Enable Cloud Sync'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncEnabledView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncStatusProvider);
    final config = ref.watch(cloudSyncConfigProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Status card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _StatusIcon(status: syncState.status),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _statusTitle(syncState.status),
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          _statusSubtitle(syncState),
                          style: TextStyle(color: AppColors.mutedText),
                        ),
                      ],
                    ),
                  ],
                ),
                if (syncState.lastSyncAt != null) ...[
                  const SizedBox(height: 16),
                  Divider(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatItem(label: 'Last Sync', value: _formatTime(syncState.lastSyncAt!)),
                      if (syncState.lastSyncResult != null)
                        _StatItem(label: 'Synced', value: '${syncState.lastSyncResult!.recordsSynced} records'),
                      if (syncState.pendingConflicts > 0)
                        _StatItem(
                          label: 'Conflicts',
                          value: '${syncState.pendingConflicts}',
                          color: AppColors.warning,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Manual sync button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: syncState.status == SyncStatus.syncing
                ? null
                : () => ref.read(syncStatusProvider.notifier).performFullSync(),
            icon: syncState.status == SyncStatus.syncing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.sync),
            label: Text(syncState.status == SyncStatus.syncing ? 'Syncing...' : 'Sync Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Conflicts section
        if (syncState.pendingConflicts > 0) ...[
          Card(
            color: AppColors.warning.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Text(
                        '${syncState.pendingConflicts} Conflict(s) Detected',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Conflicts occur when the same record was edited on different devices. Review and resolve them.',
                  style: TextStyle(color: AppColors.mutedText),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    // Navigate to conflict resolution screen
                  },
                  icon: const Icon(Icons.gavel),
                  label: const Text('Review Conflicts'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warning,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Settings
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Auto Sync'),
                subtitle: const Text('Automatically sync in background'),
                value: ref.watch(cloudSyncConfigProvider).autoSyncEnabled,
                onChanged: (v) => ref.read(cloudSyncConfigProvider.notifier).setAutoSyncEnabled(v),
                activeColor: AppColors.primary,
              ),
              if (ref.watch(cloudSyncConfigProvider).autoSyncEnabled) ...[
                ListTile(
                  title: const Text('Sync Interval'),
                  subtitle: Text('Every ${ref.watch(cloudSyncConfigProvider).autoSyncIntervalMinutes} minutes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pickSyncInterval,
                ),
              ],
              SwitchListTile(
                title: const Text('Sync on App Open'),
                subtitle: const Text('Sync when app comes to foreground'),
                value: ref.watch(cloudSyncConfigProvider).syncOnAppOpen,
                onChanged: (v) => ref.read(cloudSyncConfigProvider.notifier).setSyncOnAppOpen(v),
                activeColor: AppColors.primary,
              ),
              SwitchListTile(
                title: const Text('Wi-Fi Only'),
                subtitle: const Text('Only sync when connected to Wi-Fi'),
                value: ref.watch(cloudSyncConfigProvider).wifiOnly,
                onChanged: (v) => ref.read(cloudSyncConfigProvider.notifier).setWifiOnly(v),
                activeColor: AppColors.primary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Conflict resolution
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.gavel, color: AppColors.primary),
                title: const Text('Conflict Resolution'),
                subtitle: const Text('Review and resolve sync conflicts'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to conflict resolution screen
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.history, color: AppColors.primary),
                title: const Text('Sync History'),
                subtitle: const Text('View past sync operations'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to sync history
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _statusTitle(SyncStatus status) {
    switch (status) {
      case SyncStatus.idle:
        return 'Not Synced';
      case SyncStatus.syncing:
        return 'Syncing...';
      case SyncStatus.success:
        return 'Synced Successfully';
      case SyncStatus.conflict:
        return 'Conflicts Detected';
      case SyncStatus.error:
        return 'Sync Failed';
      case SyncStatus.offline:
        return 'Offline';
    }
  }

  String _statusSubtitle(SyncState state) {
    switch (state.status) {
      case SyncStatus.idle:
        return 'Tap "Sync Now" to start';
      case SyncStatus.syncing:
        return 'Please wait...';
      case SyncStatus.success:
        return 'All data is up to date';
      case SyncStatus.conflict:
        return '${state.pendingConflicts} conflict(s) need attention';
      case SyncStatus.error:
        return state.lastSyncResult?.errorMessage ?? 'Unknown error';
      case SyncStatus.offline:
        return 'No internet connection';
    }
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  void _pickSyncInterval() {
    // Show dialog to pick sync interval
  }

  void _goToAuth() {
    // Navigate to auth screen
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
      ],
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (status) {
      case SyncStatus.syncing:
        color = AppColors.primary;
        icon = Icons.sync;
        break;
      case SyncStatus.success:
        color = AppColors.success;
        icon = Icons.cloud_done;
        break;
      case SyncStatus.conflict:
        color = AppColors.warning;
        icon = Icons.warning_amber;
        break;
      case SyncStatus.error:
        color = AppColors.danger;
        icon = Icons.cloud_off;
        break;
      case SyncStatus.offline:
        color = AppColors.mutedText;
        icon = Icons.cloud_off;
        break;
      default:
        color = AppColors.mutedText;
        icon = Icons.cloud_queue;
    }
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}
