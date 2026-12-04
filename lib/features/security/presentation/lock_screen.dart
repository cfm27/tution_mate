import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../data/security_service.dart';
import 'providers.dart';

/// Lock screen shown when app is locked (PIN or biometric).
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pinCtrl = TextEditingController();
  String? _error;
  bool _biometricAvailable = false;
  bool _hasPin = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final service = ref.read(securityServiceProvider);
    final hasPin = await service.hasPin();
    final biometricEnabled = await service.isBiometricEnabled();
    final biometricAvailable = biometricEnabled
        ? await service.isBiometricAvailable()
        : false;

    if (mounted) {
      setState(() {
        _hasPin = hasPin;
        _biometricAvailable = biometricAvailable;
      });
    }

    // Auto-trigger biometric if available
    if (biometricAvailable) {
      _tryBiometric();
    }

    // If no security method is set up, auto-unlock
    if (!hasPin && !biometricAvailable) {
      _unlock();
    }
  }

  Future<void> _tryBiometric() async {
    final service = ref.read(securityServiceProvider);
    final success = await service.authenticateWithBiometric();
    if (success) {
      _unlock();
    }
  }

  void _unlock() {
    ref.read(appLockedProvider.notifier).state = false;
  }

  void _verifyPin() async {
    final service = ref.read(securityServiceProvider);
    final pin = _pinCtrl.text;
    final valid = await service.verifyPin(pin);
    if (valid) {
      _unlock();
    } else {
      setState(() => _error = 'Incorrect PIN');
      _pinCtrl.clear();
    }
  }

  void _forgotPin() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forgot PIN?'),
        content: const Text(
          'If you forgot your PIN, you will need to reset the app.\n\n'
          'This will delete all local data including students, fees, and settings.\n\n'
          'To reset: uninstall and reinstall Tuition Mate, then set up again.\n\n'
          'Consider enabling biometric unlock to avoid this in the future.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),

              // Lock icon
              const Icon(
                Icons.lock,
                size: 72,
                color: AppColors.primary,
              ),
              const SizedBox(height: 24),

              Text(
                'Tuition Mate is locked',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your PIN to continue',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.mutedText,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // PIN input
              if (_hasPin)
                TextField(
                  controller: _pinCtrl,
                  decoration: InputDecoration(
                    labelText: 'PIN',
                    errorText: _error,
                    counterText: '',
                  ),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _verifyPin(),
                ),

              const SizedBox(height: 24),

              // Biometric button
              if (_biometricAvailable)
                OutlinedButton.icon(
                  onPressed: _tryBiometric,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Use biometrics'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                ),

              const Spacer(),

              // Forgot PIN
              if (_hasPin)
                TextButton(
                  onPressed: _forgotPin,
                  child: const Text('Forgot PIN?'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
