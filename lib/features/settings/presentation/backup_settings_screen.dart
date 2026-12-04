import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/settings_repository.dart';
import '../domain/settings_entities.dart'
    show BackupInfo;
import 'settings_providers.dart';

/// Backup & Restore settings screen.
class BackupSettingsScreen extends ConsumerStatefulWidget {
  const BackupSettingsScreen({super.key});

  @override
  ConsumerState<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends ConsumerState<BackupSettingsScreen> {
  bool _autoBackupEnabled = false;
  int _autoBackupDayOfWeek = 1;
  int _autoBackupHour = 2;
  int _autoBackupMinute = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await ref.read(settingsRepositoryProvider).getAppSettings();
    if (mounted) {
      setState(() {
        _autoBackupEnabled = settings.autoBackupEnabled;
        _autoBackupDayOfWeek = settings.autoBackupDayOfWeek;
        _autoBackupHour = settings.autoBackupHour;
        _autoBackupMinute = settings.autoBackupMinute;
      });
    }
  }

  Future<void> _createBackup() async {
    // Show password dialog
    final password = await _showPasswordDialog('Create Backup', 'Enter a password to encrypt the backup');
    if (password == null || password.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(settingsRepositoryProvider);
      final backupFile = await repo.createBackup(password);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup created: ${backupFile.path.split('/').last}'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _restoreBackup(BackupInfo backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: Text(
          'This will replace ALL current data with the backup from ${DateFormat('dd MMM yyyy HH:mm').format(backup.createdAt)}. '
          'Current data will be lost. Continue?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final password = await _showPasswordDialog('Restore Backup', 'Enter the backup password');
    if (password == null || password.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(settingsRepositoryProvider);
      final dir = await getApplicationDocumentsDirectory();
      final backupFile = File('${dir.path}/backups/${backup.fileName}');
      
      await repo.restoreBackup(backupFile, password);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored. Restart the app.'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _shareBackup(BackupInfo backup) async {
    final repo = ref.read(settingsRepositoryProvider);
    final dir = await getApplicationDocumentsDirectory();
    final backupFile = File('${dir.path}/backups/${backup.fileName}');
    await repo.shareBackup(backupFile);
  }

  Future<void> _deleteBackup(BackupInfo backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Backup?'),
        content: Text('Delete backup from ${DateFormat('dd MMM yyyy HH:mm').format(backup.createdAt)}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(settingsRepositoryProvider);
      await repo.deleteBackup(backup.fileName);
      ref.invalidate(availableBackupsProvider);
    }
  }

  Future<String?> _showPasswordDialog(String title, String hint) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: InputDecoration(labelText: 'Password', hintText: hint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backupsAsync = ref.watch(availableBackupsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: Column(
        children: [
          // Auto-backup settings
          _SectionHeader(title: 'Automatic Backup'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Weekly Auto Backup'),
                  subtitle: const Text('Create encrypted backup automatically'),
                  value: _autoBackupEnabled,
                  onChanged: (v) => setState(() => _autoBackupEnabled = v),
                  activeColor: AppColors.primary,
                ),
                if (_autoBackupEnabled) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.calendar_today, color: AppColors.primary),
                    title: const Text('Backup Day'),
                    subtitle: Text(availableBackupDays.firstWhere((d) => d.day == _autoBackupDayOfWeek).label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _pickBackupDay(),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.access_time, color: AppColors.primary),
                    title: const Text('Backup Time'),
                    subtitle: Text('${_autoBackupHour.toString().padLeft(2, '0')}:${_autoBackupMinute.toString().padLeft(2, '0')}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _pickBackupTime(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Manual backup
          _SectionHeader(title: 'Manual Backup'),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: const Icon(Icons.backup, color: AppColors.primary),
              ),
              title: const Text('Create Backup Now'),
              subtitle: const Text('Creates an encrypted backup file'),
              trailing: _isLoading
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.chevron_right),
              onTap: _isLoading ? null : _createBackup,
            ),
          ),
          const SizedBox(height: 16),

          // Existing backups
          _SectionHeader(title: 'Existing Backups'),
          const SizedBox(height: 12),
          Expanded(
            child: backupsAsync.when(
              data: (backups) {
                if (backups.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.archive, size: 64, color: AppColors.mutedText),
                        const SizedBox(height: 16),
                        Text('No backups yet',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text('Create your first backup above',
                            style: TextStyle(color: AppColors.mutedText)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: backups.length,
                  itemBuilder: (context, i) {
                    final backup = backups[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                          child: const Icon(Icons.file_copy, color: AppColors.primary),
                        ),
                        title: Text(backup.fileName),
                        subtitle: Text('${DateFormat('dd MMM yyyy HH:mm').format(backup.createdAt)} · ${backup.formattedSize}'),
                        trailing: PopupMenuButton(
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'restore',
                              child: ListTile(leading: Icon(Icons.restore), title: Text('Restore'), dense: true),
                            ),
                            const PopupMenuItem(
                              value: 'share',
                              child: ListTile(leading: Icon(Icons.share), title: Text('Share'), dense: true),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(leading: Icon(Icons.delete, color: AppColors.danger), title: Text('Delete', style: TextStyle(color: AppColors.danger)), dense: true),
                            ),
                          ],
                          onSelected: (value) {
                            switch (value) {
                              case 'restore': _restoreBackup(backup); break;
                              case 'share': _shareBackup(backup); break;
                              case 'delete': _deleteBackup(backup); break;
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickBackupDay() async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup Day'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: availableBackupDays.map((d) {
            return RadioListTile<int>(
              title: Text(d.label),
              value: d.day,
              groupValue: _autoBackupDayOfWeek,
              onChanged: (v) => Navigator.pop(context, v),
            );
          }).toList(),
        ),
      ),
    );
    if (result != null && mounted) setState(() => _autoBackupDayOfWeek = result);
  }

  Future<void> _pickBackupTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _autoBackupHour, minute: _autoBackupMinute),
    );
    if (time != null && mounted) {
      setState(() {
        _autoBackupHour = time.hour;
        _autoBackupMinute = time.minute;
      });
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedText,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
