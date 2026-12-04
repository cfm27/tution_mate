import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Service for handling PIN and biometric authentication.
class SecurityService {
  SecurityService({FlutterSecureStorage? storage, LocalAuthentication? auth})
      : _storage = storage ?? const FlutterSecureStorage(),
        _auth = auth ?? LocalAuthentication();

  final FlutterSecureStorage _storage;
  final LocalAuthentication _auth;

  static const _pinKey = 'user_pin';
  static const _biometricEnabledKey = 'biometric_enabled';
  static const _lockTimeoutKey = 'lock_timeout_minutes';

  // ── PIN ──────────────────────────────────────────────────────────

  Future<bool> hasPin() async {
    final pin = await _storage.read(key: _pinKey);
    return pin != null && pin.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    await _storage.write(key: _pinKey, value: pin);
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: _pinKey);
    return stored == pin;
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _pinKey);
  }

  // ── Biometric ─────────────────────────────────────────────────────

  Future<bool> isBiometricAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final types = await _auth.getAvailableBiometrics();
      return types.isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> isBiometricEnabled() async {
    final val = await _storage.read(key: _biometricEnabledKey);
    return val == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(
      key: _biometricEnabledKey,
      value: enabled.toString(),
    );
  }

  Future<bool> authenticateWithBiometric() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Unlock Tuition Mate',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } on PlatformException {
      return false;
    }
  }

  // ── Lock timeout ─────────────────────────────────────────────────

  /// Lock timeout in minutes. Default 1 minute.
  Future<int> getLockTimeout() async {
    final val = await _storage.read(key: _lockTimeoutKey);
    return int.tryParse(val ?? '') ?? 1;
  }

  Future<void> setLockTimeout(int minutes) async {
    await _storage.write(key: _lockTimeoutKey, value: minutes.toString());
  }

  // ── Reset (Forgot PIN) ──────────────────────────────────────────

  /// Clear all security data. Recovery path: reinstall or contact support.
  Future<void> resetSecurity() async {
    await _storage.deleteAll();
  }
}
