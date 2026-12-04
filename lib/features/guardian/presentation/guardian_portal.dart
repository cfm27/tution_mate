import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../students/data/student_repository.dart';
import '../../fees/data/fee_repository.dart';
import '../../attendance/data/attendance_repository.dart';
import '../domain/cloud_entities.dart';

/// Guardian portal - read-only view for guardians.
class GuardianPortalScreen extends ConsumerWidget {
  const GuardianPortalScreen({super.key, required this.accessToken});

  final String accessToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // In a real app, this would validate the access token and fetch the guardian's students
    // For now, we'll show a placeholder
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guardian Portal'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.family_restroom, size: 80, color: AppColors.primary),
            const SizedBox(height: 24),
            Text(
              'Guardian Portal',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              'View your child\'s fee status, attendance, and receipts',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => context.go('/guardian/students'),
              icon: const Icon(Icons.people),
              label: const Text('View Children'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Guardian student list.
class GuardianStudentsScreen extends ConsumerWidget {
  const GuardianStudentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // In a real app, this would fetch students linked to the authenticated guardian
    // using RLS policies in Supabase
    return Scaffold(
      appBar: AppBar(title: const Text('My Children')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people, size: 64, color: AppColors.mutedText),
            const SizedBox(height: 16),
            Text('No children linked yet',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Contact your teacher to link your account',
                style: TextStyle(color: AppColors.mutedText)),
          ],
        ),
      ),
    );
  }
}

/// Guardian student detail - fee status, receipts, attendance.
class GuardianStudentDetailScreen extends ConsumerWidget {
  const GuardianStudentDetailScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Details')),
      body: Center(
        child: Text('Student details for $studentId - Fee status, receipts, attendance'),
      ),
    );
  }
}

/// Guardian login screen - simple OTP or link-based.
class GuardianLoginScreen extends ConsumerStatefulWidget {
  const GuardianLoginScreen({super.key});

  @override
  ConsumerState<GuardianLoginScreen> createState() => _GuardianLoginScreenState();
}

class _GuardianLoginScreenState extends ConsumerState<GuardianLoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    // In a real app, this would call Supabase auth for guardian
    setState(() {
      _otpSent = true;
    });
  }

  Future<void> _verifyOtp() async {
    // Verify OTP and get access token
    // Then navigate to portal
    context.go('/guardian');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Guardian Login')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.family_restroom, size: 80, color: AppColors.primary),
            const SizedBox(height: 24),
            Text(
              'Guardian Portal',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your phone number to receive a login code',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 32),
            if (!_otpSent) ...[
              TextFormField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: '01712345678',
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _sendOtp,
                  child: const Text('Send Code'),
                ),
              ),
            ] else ...[
              TextFormField(
                controller: _otpCtrl,
                decoration: const InputDecoration(
                  labelText: '6-digit Code',
                  hintText: '123456',
                ),
                maxLength: 6,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyOtp,
                  child: const Text('Verify & Enter'),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => setState(() => _otpSent = false),
                child: const Text('Resend Code'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
