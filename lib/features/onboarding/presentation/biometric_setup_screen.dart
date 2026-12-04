import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import 'providers.dart';
import '../../security/presentation/providers.dart';

class BiometricSetupScreen extends ConsumerStatefulWidget {
  const BiometricSetupScreen({super.key});

  @override
  ConsumerState<BiometricSetupScreen> createState() =>
      _BiometricSetupScreenState();
}

class _BiometricSetupScreenState extends ConsumerState<BiometricSetupScreen> {
  bool _available = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final service = ref.read(securityServiceProvider);
    final available = await service.isBiometricAvailable();
    if (mounted) {
      setState(() {
        _available = available;
        _checking = false;
      });
    }
  }

  Future<void> _enable() async {
    final service = ref.read(securityServiceProvider);
    final success = await service.authenticateWithBiometric();
    if (success) {
      await service.setBiometricEnabled(true);
    }
    _finish();
  }

  void _skip() {
    _finish();
  }

  void _finish() async {
    // Save teacher profile
    final repo = ref.read(onboardingRepositoryProvider);
    final draft = ref.read(onboardingDraftProvider);
    await repo.saveTeacherProfile(draft);

    // Refresh onboarding complete status so the router redirect picks it up
    await ref.refresh(onboardingCompleteProvider);

    // Navigate to home (clear stack)
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biometric unlock'),
      ),
      body: _checking
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),

                  // Icon
                  Icon(
                    _available ? Icons.fingerprint : Icons.phonelock,
                    size: 64,
                    color: _available ? AppColors.primary : AppColors.mutedText,
                  ),
                  const SizedBox(height: 16),

                  Text(
                    _available ? 'Enable biometric unlock' : 'Biometric not available',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _available
                        ? 'Use your fingerprint or face to unlock the app quickly.'
                        : 'Your device does not support biometrics. You can still use your PIN.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.mutedText,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),

                  if (_available) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _enable,
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('Enable biometrics'),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: _available
                        ? OutlinedButton(
                            onPressed: _skip,
                            child: const Text('Skip for now'),
                          )
                        : ElevatedButton(
                            onPressed: _skip,
                            child: const Text('Continue'),
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
