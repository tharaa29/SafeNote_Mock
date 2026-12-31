import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight local persistence helper for SafeNote app preferences.
abstract final class AppPreferences {
  static const String onboardingCompleteKey = 'safenote_onboarding_complete';
  static const String themeModeKey = 'safenote_theme_mode';

  static Future<bool> isOnboardingComplete() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(onboardingCompleteKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setOnboardingComplete(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(onboardingCompleteKey, value);
    } catch (_) {
      // Ignore storage errors so navigation is never blocked.
    }
  }

  static Future<ThemeMode> getThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(themeModeKey);
      return switch (stored) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
    } catch (_) {
      return ThemeMode.light;
    }
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(themeModeKey, mode.name);
    } catch (_) {
      // Ignore storage errors.
    }
  }
}
