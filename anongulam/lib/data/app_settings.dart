import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_strings.dart';

/// A saved on/off preference. Reading it is just [value]; changing it through
/// [set] writes to disk, so a choice survives closing the app.
class BoolSetting extends ValueNotifier<bool> {
  final String key;
  final bool defaultValue;

  BoolSetting(this.key, this.defaultValue) : super(defaultValue);

  Future<void> set(bool newValue) async {
    if (value == newValue) return;
    value = newValue;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, newValue);
  }

  void _load(SharedPreferences prefs) => value = prefs.getBool(key) ?? value;
}

/// The language the app writes its text in.
class LanguageSetting extends ValueNotifier<AppLanguage> {
  static const key = 'settings_language';

  LanguageSetting() : super(AppLanguage.taglish);

  Future<void> set(AppLanguage newValue) async {
    if (value == newValue) return;
    value = newValue;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, newValue.code);
  }

  void _load(SharedPreferences prefs) {
    final code = prefs.getString(key);
    value = AppLanguage.values.firstWhere(
      (l) => l.code == code,
      orElse: () => AppLanguage.taglish,
    );
  }
}

/// Every preference the Settings and Notifications screens can change.
///
/// Values live in SharedPreferences and are exposed as listenables, so a screen
/// showing a setting updates the moment it is changed anywhere else.
class AppSettings {
  AppSettings._();

  /// Master switch. With this off nothing is added to the notification feed —
  /// see `NotificationStore`.
  static final notifications = BoolSetting('settings_notifications', true);
  static final soundEffects = BoolSetting('settings_sound_effects', true);

  /// Taglish by default — it is how most people here actually talk.
  static final language = LanguageSetting();

  static List<BoolSetting> get _flags => [
        notifications,
        soundEffects,
      ];

  /// Reads saved preferences. Call once before runApp so the first frame is
  /// already drawn with the user's choices.
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    for (final flag in _flags) {
      flag._load(prefs);
    }
    language._load(prefs);
  }

  /// Puts every preference back to its default — used by Clear Cache only if
  /// the user asks for it there; kept here so the defaults live in one place.
  static Future<void> resetToDefaults() async {
    for (final flag in _flags) {
      await flag.set(flag.defaultValue);
    }
    await language.set(AppLanguage.taglish);
  }
}
