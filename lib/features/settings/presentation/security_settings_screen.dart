import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../security/data/security_service.dart';
import '../data/settings_repository.dart';
import '../domain/settings_entities.dart'
    show AppLockSettings;
import 'settings_providers.dart';

/// Security settings screen - PIN, biometric, lock timeout.
class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  ConsumerState<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends ConsumerState<SecuritySettingsScreen> {
  bool _pinEnabled = false;
  bool _biometricEnabled = false;
  int _lockTimeoutMinutes = 1;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final securityService = ref.read(settingsRepositoryProvider)..getAppLockSettings();
    final lockSettings = await ref.read(settingsRepositoryProvider).getAppLockSettings();
    final securitySvc = SecurityService();
    final biometricAvailable = await securitySvc.isBiometricAvailable();
    
    if (mounted) {
      setState(() {
        _lockTimeoutMinutes = lockSettings.lockTimeoutMinutes;
        _biometricEnabled = lockSettings.biometricEnabled && biometricAvailable;
        _pinEnabled = lockSettings.pinEnabled;
      });
    }
  }

  Future<void> _togglePin(bool enabled) async {
    if (enabled) {
      // Navigate to PIN setup
      context.push('/settings/security/pin-setup').then((_) => _loadSettings());
    } else {
      final securityService = SecurityService();
      await securityService.clearPin();
      if (mounted) {
        setState(() => _pinEnabled = false);
        _biometricEnabled = false; // Biometric requires PIN
      }
    }
  }

  Future<void> _toggleBiometric(bool enabled) async {
    final securityService = SecurityService();
    if (enabled) {
      final success = await securityService.authenticateWithBiometric();
      if (success) {
        await securityService.setBiometricEnabled(true);
        if (mounted) setState(() => _biometricEnabled = true);
      }
    } else {
      await securityService.setBiometricEnabled(false);
      if (mounted) setState(() => _biometricEnabled = false);
    }
  }

  Future<void> _changeLockTimeout() async {
    final result = await showDialog<int>(
      context: context,
      builder: (context) => _LockTimeoutDialog(current: _lockTimeoutMinutes),
    );
    if (result != null && mounted) {
      setState(() => _lockTimeoutMinutes = result);
      // Save to settings
      await ref.read(settingsRepositoryProvider).updateAppLockSettings(
        AppLockSettings(
          lockTimeoutMinutes: result,
          biometricEnabled: _biometricEnabled,
          pinEnabled: _pinEnabled,
        ),
      );
    }
  }

  Future<void> _changePin() async {
    context.push('/settings/security/pin-setup').then((_) => _loadSettings());
  }

  Future<void> _reconfigureBiometric() async {
    final securityService = SecurityService();
    await securityService.setBiometricEnabled(false);
    await securityService.authenticateWithBiometric();
    await securityService.setBiometricEnabled(true);
    _loadSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // PIN section
          _SectionHeader(title: 'App Lock'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('PIN Lock'),
                  subtitle: const Text('Require 4-digit PIN to open the app'),
                  value: _pinEnabled,
                  onChanged: _togglePin,
                  activeColor: AppColors.primary,
                ),
                if (_pinEnabled) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.lock_reset, color: AppColors.primary),
                    title: const Text('Change PIN'),
                    subtitle: const Text('Update your 4-digit PIN'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _changePin,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Biometric section
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Biometric Unlock'),
                  subtitle: const Text('Use fingerprint or face to unlock'),
                  value: _biometricEnabled,
                  onChanged: _pinEnabled ? _toggleBiometric : null,
                  activeColor: AppColors.primary,
                ),
                if (!_pinEnabled) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Enable PIN lock first to use biometric unlock',
                      style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                    ),
                  ),
                ],
                if (_biometricEnabled) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.fingerprint, color: AppColors.primary),
                    title: const Text('Reconfigure Biometric'),
                    subtitle: const Text('Update registered fingerprint/face'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _reconfigureBiometric,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Lock timeout
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.timer, color: AppColors.primary),
                  title: const Text('Auto-lock Timeout'),
                  subtitle: Text('Lock after $_lockTimeoutMinutes minute(s) in background'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _changeLockTimeout,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Forgot PIN info
          _SectionHeader(title: 'Recovery'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber, color: AppColors.warning),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Forgot PIN?',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'If you forget your PIN, you will need to uninstall and reinstall the app. '
                  'This will delete all local data including students, fees, attendance, and settings. '
                  'Consider enabling biometric unlock to avoid this situation.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                        height: 1.5,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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

class _LockTimeoutDialog extends StatefulWidget {
  const _LockTimeoutDialog({required this.current});

  final int current;

  @override
  State<_LockTimeoutDialog> createState() => _LockTimeoutDialogState();
}

class _LockTimeoutDialogState extends State<_LockTimeoutDialog> {
  late int _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Auto-lock Timeout'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [1, 5, 15, 30, 60].map((minutes) {
          return RadioListTile<int>(
            title: Text(minutes == 1 ? '1 minute' : '$minutes minutes'),
            value: minutes,
            groupValue: _selected,
            onChanged: (v) => setState(() => _selected = v!),
          );
        }).toList(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _selected),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
