import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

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
/// Stores a per-account random salt and a pure-Dart SHA-256 password digest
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

  // Pure-Dart FIPS 180-4 SHA-256 constants.
  static const List<int> _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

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
    final salt = _generateSalt();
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
      final matches =
          normalizedEmail == storedEmail && _constantTimeEquals(candidateHash, storedHash);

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

  /// Generates a 16-byte cryptographically random salt encoded as hex.
  static String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return _bytesToHex(bytes);
  }

  /// Computes a salted SHA-256 hex digest (iterated for basic key stretching).
  static String hashPassword(String password, String salt) {
    List<int> data = utf8.encode('$salt:$password');
    for (var i = 0; i < 1024; i++) {
      data = _sha256Bytes(data);
    }
    return _bytesToHex(data);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static int _rotr(int x, int n) => ((x & 0xFFFFFFFF) >> n) | ((x << (32 - n)) & 0xFFFFFFFF);

  static List<int> _sha256Bytes(List<int> input) {
    final msg = List<int>.from(input);
    final bitLen = msg.length * 8;
    msg.add(0x80);
    while ((msg.length % 64) != 56) {
      msg.add(0);
    }
    final high = (bitLen ~/ 0x100000000) & 0xFFFFFFFF;
    final low = bitLen & 0xFFFFFFFF;
    for (var s = 24; s >= 0; s -= 8) {
      msg.add((high >> s) & 0xFF);
    }
    for (var s = 24; s >= 0; s -= 8) {
      msg.add((low >> s) & 0xFF);
    }

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = List<int>.filled(64, 0);
    for (var offset = 0; offset < msg.length; offset += 64) {
      for (var i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = ((msg[j] << 24) | (msg[j + 1] << 16) | (msg[j + 2] << 8) | msg[j + 3]) &
            0xFFFFFFFF;
      }
      for (var i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
        final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xFFFFFFFF) & g);
        final temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xFFFFFFFF;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xFFFFFFFF;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xFFFFFFFF;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xFFFFFFFF;
      }

      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
      h5 = (h5 + f) & 0xFFFFFFFF;
      h6 = (h6 + g) & 0xFFFFFFFF;
      h7 = (h7 + h) & 0xFFFFFFFF;
    }

    final out = <int>[];
    for (final v in <int>[h0, h1, h2, h3, h4, h5, h6, h7]) {
      out.add((v >> 24) & 0xFF);
      out.add((v >> 16) & 0xFF);
      out.add((v >> 8) & 0xFF);
      out.add(v & 0xFF);
    }
    return out;
  }

  static String _bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
