import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/supabase_service.dart';
import 'auth_provider.dart';

/// Cloud authentication screen - OTP login via email or phone.
class CloudAuthScreen extends ConsumerStatefulWidget {
  const CloudAuthScreen({super.key});

  @override
  ConsumerState<CloudAuthScreen> createState() => _CloudAuthScreenState();
}

class _CloudAuthScreenState extends ConsumerState<CloudAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  
  bool _isPhone = false;
  bool _otpSent = false;
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _contactCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authService = ref.read(authServiceProvider);
      if (_isPhone) {
        await authService.sendPhoneOtp(_contactCtrl.text.trim());
      } else {
        await authService.sendEmailOtp(_contactCtrl.text.trim());
      }

      if (mounted) {
        setState(() {
          _otpSent = true;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('OTP sent to ${_contactCtrl.text.trim()}')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpCtrl.text.length != 6) {
      setState(() => _error = 'Enter 6-digit OTP');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authService = ref.read(authServiceProvider);
      await authService.verifyOtp(
        type: _isPhone ? 'phone' : 'email',
        contact: _contactCtrl.text.trim(),
        code: _otpCtrl.text.trim(),
      );

      if (mounted) {
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cloud Sign In')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 32),

                // Icon
                Icon(
                  Icons.cloud_sync,
                  size: 80,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 24),

                // Title
                Text(
                  'Sign in to Cloud',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sync your data across devices and enable guardian portal',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                if (!_otpSent) ...[
                  // Email/Phone toggle
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Email'),
                        icon: Icon(Icons.email),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Phone'),
                        icon: Icon(Icons.phone),
                      ),
                    ],
                    selected: {_isPhone},
                    onSelectionChanged: (set) => setState(() => _isPhone = set.first),
                  ),
                  const SizedBox(height: 24),

                  // Contact input
                  TextFormField(
                    controller: _contactCtrl,
                    decoration: InputDecoration(
                      labelText: _isPhone ? 'Phone Number' : 'Email Address',
                      hintText: _isPhone ? '01712345678' : 'teacher@example.com',
                      prefixIcon: Icon(_isPhone ? Icons.phone : Icons.email),
                      border: const OutlineInputBorder(),
                      errorText: _error,
                    ),
                    keyboardType: _isPhone ? TextInputType.phone : TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Enter ${_isPhone ? 'phone' : 'email'}';
                      }
                      if (!_isPhone && !v.contains('@')) {
                        return 'Enter a valid email';
                      }
                      if (_isPhone && v.length < 10) {
                        return 'Enter a valid phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Send OTP button
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _sendOtp,
                      child: _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Send OTP'),
                    ),
                  ),
                ] else ...[
                  // OTP input
                  TextFormField(
                    controller: _otpCtrl,
                    decoration: InputDecoration(
                      labelText: 'Enter 6-digit OTP',
                      hintText: '123456',
                      prefixIcon: const Icon(Icons.lock),
                      border: const OutlineInputBorder(),
                      errorText: _error,
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    validator: (v) {
                      if (v == null || v.length != 6) {
                        return 'Enter 6-digit OTP';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Verify OTP button
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _verifyOtp,
                      child: _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Verify & Sign In'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Resend OTP
                  TextButton(
                    onPressed: _isLoading ? null : () {
                      setState(() {
                        _otpSent = false;
                        _otpCtrl.clear();
                      });
                      _sendOtp();
                    },
                    child: const Text('Resend OTP'),
                  ),
                ],

                const Spacer(),

                // Skip for now
                TextButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Skip for now (offline mode)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
