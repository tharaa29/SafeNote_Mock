import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import '../utils/crypto_utils.dart';

/// Result returned by [AuthService.signIn] and [AuthService.register].
class AuthResult {
  const AuthResult._({
    required this.success,
    this.errorMessage,
    this.lockoutSecondsRemaining = 0,
  });

  const AuthResult.ok() : this._(success: true);

  const AuthResult.failure(
    String message, {
    int lockoutSecondsRemaining = 0,
  }) : this._(
          success: false,
          errorMessage: message,
          lockoutSecondsRemaining: lockoutSecondsRemaining,
        );

  final bool success;
  final String? errorMessage;
  final int lockoutSecondsRemaining;
}

/// Offline-first local authentication service for SafeNote.
///
/// Stores a per-account random salt and iterated SHA-256 password digest
/// in [SharedPreferences] so plaintext passwords are never saved.
/// Also enforces a temporary cooldown after 5 consecutive failed sign-in attempts.
abstract final class AuthService {
  static const String _emailKey = 'safenote_auth_email';
  static const String _fullNameKey = 'safenote_auth_full_name';
  static const String _usernameKey = 'safenote_auth_username';
  static const String _phoneKey = 'safenote_auth_phone';
  static const String _saltKey = 'safenote_auth_salt';
  static const String _passwordHashKey = 'safenote_auth_password_hash';
  static const String _signedInKey = 'safenote_auth_signed_in';
  static const String _failedAttemptsKey = 'safenote_auth_failed_attempts';
  static const String _lockoutUntilKey = 'safenote_auth_lockout_until_ms';

  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  static Future<bool> hasLocalAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString(_emailKey);
      final hash = prefs.getString(_passwordHashKey);
      return email != null && email.isNotEmpty && hash != null && hash.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isSignedIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_signedInKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> getSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_emailKey);
    } catch (_) {
      return null;
    }
  }

  static Future<UserProfile?> getUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString(_emailKey);
      if (email == null || email.isEmpty) return null;
      return UserProfile(
        fullName: prefs.getString(_fullNameKey) ?? '',
        username: prefs.getString(_usernameKey) ?? '',
        email: email,
        phone: prefs.getString(_phoneKey) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<AuthResult> register({
    required String email,
    required String password,
    required bool rememberMe,
    String fullName = '',
    String username = '',
    String phone = '',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final salt = CryptoUtils.generateRandomHex(16);
    final digest = hashPassword(password, salt);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_emailKey, normalizedEmail);
      await prefs.setString(_fullNameKey, fullName.trim());
      await prefs.setString(_usernameKey, username.trim());
      await prefs.setString(_phoneKey, phone.trim());
      await prefs.setString(_saltKey, salt);
      await prefs.setString(_passwordHashKey, digest);
      await prefs.setBool(_signedInKey, rememberMe);
      await prefs.setInt(_failedAttemptsKey, 0);
      await prefs.remove(_lockoutUntilKey);
      return const AuthResult.ok();
    } catch (_) {
      return const AuthResult.failure('Could not save your account locally.');
    }
  }

  static Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lockoutUntilMs = prefs.getInt(_lockoutUntilKey) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (lockoutUntilMs > nowMs) {
        final remaining = ((lockoutUntilMs - nowMs) / 1000).ceil();
        return AuthResult.failure(
          'Too many failed attempts. Try again in ${remaining}s.',
          lockoutSecondsRemaining: remaining,
        );
      }

      final storedEmail = prefs.getString(_emailKey);
      final storedSalt = prefs.getString(_saltKey);
      final storedHash = prefs.getString(_passwordHashKey);

      if (storedEmail == null || storedSalt == null || storedHash == null) {
        return const AuthResult.failure(
          'No local account found. Switch to Create Account first.',
        );
      }

      final normalizedEmail = email.trim().toLowerCase();
      final candidateHash = hashPassword(password, storedSalt);
      final matches = normalizedEmail == storedEmail &&
          CryptoUtils.constantTimeEquals(candidateHash, storedHash);

      if (!matches) {
        final attempts = (prefs.getInt(_failedAttemptsKey) ?? 0) + 1;
        if (attempts >= maxFailedAttempts) {
          final unlockAt = nowMs + lockoutDuration.inMilliseconds;
          await prefs.setInt(_failedAttemptsKey, 0);
          await prefs.setInt(_lockoutUntilKey, unlockAt);
          return AuthResult.failure(
            'Too many failed attempts. Locked for ${lockoutDuration.inSeconds}s.',
            lockoutSecondsRemaining: lockoutDuration.inSeconds,
          );
        }
        await prefs.setInt(_failedAttemptsKey, attempts);
        final left = maxFailedAttempts - attempts;
        return AuthResult.failure(
          'Invalid email or password ($left attempt${left == 1 ? '' : 's'} remaining).',
        );
      }

      await prefs.setInt(_failedAttemptsKey, 0);
      await prefs.remove(_lockoutUntilKey);
      await prefs.setBool(_signedInKey, rememberMe);
      return const AuthResult.ok();
    } catch (_) {
      return const AuthResult.failure('Unable to verify credentials right now.');
    }
  }

  static Future<bool> updateProfile(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_fullNameKey, profile.fullName.trim());
      await prefs.setString(_usernameKey, profile.username.trim().toLowerCase());
      await prefs.setString(_phoneKey, profile.phone.trim());
      if (profile.email.trim().isNotEmpty) {
        await prefs.setString(_emailKey, profile.email.trim().toLowerCase());
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> signOut() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_signedInKey, false);
    } catch (_) {
      // Ignore storage errors during sign-out.
    }
  }

  static Future<void> resetLocalAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_emailKey);
      await prefs.remove(_fullNameKey);
      await prefs.remove(_usernameKey);
      await prefs.remove(_phoneKey);
      await prefs.remove(_saltKey);
      await prefs.remove(_passwordHashKey);
      await prefs.setBool(_signedInKey, false);
      await prefs.setInt(_failedAttemptsKey, 0);
      await prefs.remove(_lockoutUntilKey);
    } catch (_) {
      // Ignore storage errors during reset.
    }
  }

  /// Computes a salted, iterated SHA-256 hex digest.
  static String hashPassword(String password, String salt) {
    List<int> data = utf8.encode('$salt:$password');
    for (var i = 0; i < 1024; i++) {
      data = CryptoUtils.sha256Bytes(data);
    }
    return CryptoUtils.bytesToHex(data);
  }
}
