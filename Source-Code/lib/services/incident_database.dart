import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/incident.dart';
import '../utils/crypto_utils.dart';

/// Metadata describing the current encrypted SafeNote incident database.
class DatabaseStatus {
  const DatabaseStatus({
    required this.schemaVersion,
    required this.recordCount,
    required this.isEncrypted,
    required this.integrityVerified,
    this.lastSavedAt,
  });

  final int schemaVersion;
  final int recordCount;
  final bool isEncrypted;
  final bool integrityVerified;
  final DateTime? lastSavedAt;
}

/// Encrypted, integrity-verified local database for SafeNote incidents.
///
/// Encrypts the serialized incident table with a random 256-bit key using
/// SHA-256 CTR + HMAC-SHA256 (Encrypt-then-MAC) before persisting it to
/// [SharedPreferences], keeping full Android + Web compatibility.
/// Automatically migrates legacy plaintext `safenote_incidents_v1` records.
///
/// Note: For production Android deployment, move [_keyStorageKey] into
/// platform hardware keystore storage (e.g., `flutter_secure_storage`).
abstract final class IncidentDatabase {
  static const int schemaVersion = 2;
  static const String _dbStorageKey = 'safenote_incidents_db_v2';
  static const String _legacyStorageKey = 'safenote_incidents_v1';
  static const String _keyStorageKey = 'safenote_incidents_db_key_v2';
  static const String _lastSavedKey = 'safenote_incidents_db_saved_at';

  static Future<List<int>> _getOrCreateKey(SharedPreferences prefs) async {
    final existingHex = prefs.getString(_keyStorageKey);
    if (existingHex != null && existingHex.length == 64) {
      return CryptoUtils.hexToBytes(existingHex);
    }
    final key = CryptoUtils.generateRandomBytes(32);
    await prefs.setString(_keyStorageKey, CryptoUtils.bytesToHex(key));
    return key;
  }

  /// Reads all incidents, verifying the HMAC integrity tag before decoding.
  /// Returns `null` if no database exists yet.
  /// Throws [FormatException] if encrypted data fails integrity verification.
  static Future<List<Incident>?> readAll() async {
    final prefs = await SharedPreferences.getInstance();
    final envelope = prefs.getString(_dbStorageKey);

    if (envelope != null && envelope.isNotEmpty) {
      final key = await _getOrCreateKey(prefs);
      final jsonText = CryptoUtils.decryptText(envelope, key);
      final payload = jsonDecode(jsonText) as Map<String, dynamic>;
      final rawList = payload['records'] as List<dynamic>? ?? const <dynamic>[];
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(Incident.fromJson)
          .toList();
    }

    // Transparently migrate legacy plaintext incidents if present.
    final legacyRaw = prefs.getString(_legacyStorageKey);
    if (legacyRaw != null && legacyRaw.isNotEmpty) {
      final decoded = jsonDecode(legacyRaw) as List<dynamic>;
      final migrated = decoded
          .whereType<Map<String, dynamic>>()
          .map(Incident.fromJson)
          .toList();
      await writeAll(migrated);
      await prefs.remove(_legacyStorageKey);
      return migrated;
    }

    return null;
  }

  /// Encrypts and persists the full incident table with a fresh random nonce & MAC.
  static Future<void> writeAll(List<Incident> incidents) async {
    final prefs = await SharedPreferences.getInstance();
    final key = await _getOrCreateKey(prefs);
    final nowIso = DateTime.now().toIso8601String();
    final payload = jsonEncode(<String, dynamic>{
      'schemaVersion': schemaVersion,
      'updatedAt': nowIso,
      'records': incidents.map((e) => e.toJson()).toList(),
    });
    final envelope = CryptoUtils.encryptText(payload, key);
    await prefs.setString(_dbStorageKey, envelope);
    await prefs.setString(_lastSavedKey, nowIso);
  }

  /// Inserts a new incident record at the top of the database.
  static Future<List<Incident>> insert(Incident incident) async {
    final current = await readAll() ?? <Incident>[];
    final updated = <Incident>[incident, ...current];
    await writeAll(updated);
    return updated;
  }

  /// Updates an existing incident record matched by [Incident.id].
  static Future<List<Incident>> update(Incident incident) async {
    final current = await readAll() ?? <Incident>[];
    final updated = current
        .map((item) => item.id == incident.id ? incident : item)
        .toList();
    await writeAll(updated);
    return updated;
  }

  /// Deletes an incident record by [id].
  static Future<List<Incident>> deleteById(String id) async {
    final current = await readAll() ?? <Incident>[];
    final updated = current.where((item) => item.id != id).toList();
    await writeAll(updated);
    return updated;
  }

  /// Returns current database health, encryption, and integrity metadata.
  static Future<DatabaseStatus> getStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final envelope = prefs.getString(_dbStorageKey);
      final savedIso = prefs.getString(_lastSavedKey);
      final savedAt = savedIso != null ? DateTime.tryParse(savedIso) : null;

      if (envelope == null || envelope.isEmpty) {
        return DatabaseStatus(
          schemaVersion: schemaVersion,
          recordCount: 0,
          isEncrypted: true,
          integrityVerified: true,
          lastSavedAt: savedAt,
        );
      }

      final records = await readAll() ?? const <Incident>[];
      return DatabaseStatus(
        schemaVersion: schemaVersion,
        recordCount: records.length,
        isEncrypted: envelope.startsWith('v2:'),
        integrityVerified: true,
        lastSavedAt: savedAt,
      );
    } catch (_) {
      return const DatabaseStatus(
        schemaVersion: schemaVersion,
        recordCount: 0,
        isEncrypted: true,
        integrityVerified: false,
      );
    }
  }

  /// Clears stored records (retaining the encryption key).
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dbStorageKey);
    await prefs.remove(_legacyStorageKey);
    await prefs.remove(_lastSavedKey);
  }
}
