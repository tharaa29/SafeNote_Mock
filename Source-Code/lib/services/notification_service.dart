import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';

/// Offline-first persistence helper for SafeNote incident update notifications.
abstract final class NotificationService {
  static const String _storageKey = 'safenote_notifications_v1';
  static const String _enabledKey = 'safenote_notifications_enabled';
  static const int maxStoredNotifications = 50;

  static List<AppNotification> defaultNotifications() {
    final now = DateTime.now();
    return <AppNotification>[
      AppNotification(
        id: 'NTF-1',
        title: 'Critical incident flagged',
        message: 'INC-101 "Suspicious login attempt flagged" requires immediate attention.',
        type: NotificationType.criticalAlert,
        incidentId: 'INC-101',
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
      AppNotification(
        id: 'NTF-2',
        title: 'Status updated to In Progress',
        message: 'INC-102 "Lobby access badge reader delay" is actively being handled.',
        type: NotificationType.statusChanged,
        incidentId: 'INC-102',
        createdAt: now.subtract(const Duration(hours: 2, minutes: 30)),
        isRead: true,
      ),
    ];
  }

  static Future<bool> isEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_enabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, enabled);
    } catch (_) {
      // Ignore storage errors.
    }
  }

  static Future<List<AppNotification>> loadNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        final seeded = defaultNotifications();
        await saveNotifications(seeded);
        return seeded;
      }
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
    } catch (_) {
      return defaultNotifications();
    }
  }

  static Future<void> saveNotifications(List<AppNotification> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = items.take(maxStoredNotifications).toList();
      final encoded = jsonEncode(trimmed.map((e) => e.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (_) {
      // Ignore storage errors.
    }
  }
}
