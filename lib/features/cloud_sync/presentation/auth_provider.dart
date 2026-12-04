import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/cloud/supabase_config.dart';
import '../data/supabase_service.dart';
import '../domain/cloud_entities.dart';

/// Provider for Supabase service.
final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService.instance;
});

/// Provider for Supabase initialization.
final supabaseInitProvider = FutureProvider<void>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  await service.initialize();
});

/// Provider for current user.
final currentUserProvider = StreamProvider<User?>((ref) {
  final service = ref.watch(supabaseServiceProvider);
  // Ensure initialized
  await service.initialize();
  return service.authStateChanges.map((state) => state.session?.user);
});

/// Provider for authentication state.
final authStateProvider = StreamProvider<AuthState>((ref) {
  final service = ref.watch(supabaseServiceProvider);
  await service.initialize();
  return service.authStateChanges;
});

/// Provider for whether user is authenticated.
final isAuthenticatedProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider).value;
  return user != null;
});

/// Auth service for OTP login.
class AuthService {
  AuthService(this._supabase);

  final SupabaseService _supabase;

  /// Send OTP to email.
  Future<void> sendEmailOtp(String email) async {
    await _supabase.signInWithEmailOtp(email);
  }

  /// Send OTP to phone.
  Future<void> sendPhoneOtp(String phone) async {
    await _supabase.signInWithPhoneOtp(phone);
  }

  /// Verify OTP code.
  Future<void> verifyOtp({
    required String type, // 'email' or 'phone'
    required String contact,
    required String code,
  }) async {
    await _supabase.verifyOtp(type: type, contact: contact, code: code);
  }

  /// Sign out.
  Future<void> signOut() async {
    await _supabase.signOut();
  }

  /// Get current user.
  User? getCurrentUser() {
    return _supabase.currentUser;
  }

  /// Check if authenticated.
  bool isAuthenticated() {
    return _supabase.isAuthenticated;
  }
}

/// Provider for auth service.
final authServiceProvider = Provider<AuthService>((ref) {
  final supabase = ref.watch(supabaseServiceProvider);
  return AuthService(supabase);
});
