import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/security_service.dart';

/// Provider for security service.
final securityServiceProvider = Provider<SecurityService>((ref) {
  return SecurityService();
});

/// Provider for whether the app is currently locked.
final appLockedProvider = StateProvider<bool>((ref) => false);

/// Provider for PIN setup completion.
final pinSetupCompleteProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(securityServiceProvider);
  return service.hasPin();
});
