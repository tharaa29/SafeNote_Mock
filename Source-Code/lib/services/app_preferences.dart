import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight local persistence helper for SafeNote app preferences.
abstract final class AppPreferences {
  static const String onboardingCompleteKey = 'safenote_onboarding_complete';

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
}
