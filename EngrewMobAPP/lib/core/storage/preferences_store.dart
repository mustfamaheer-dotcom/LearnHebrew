import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/storage_keys.dart';

/// Non-sensitive UI preference storage backed by [SharedPreferences].
///
/// Never store JWTs, passwords, or PII here; use [SecureTokenStore].
class PreferencesStore {
  const PreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  ThemeMode get themeMode {
    return switch (_prefs.getString(StorageKeys.themeMode)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(StorageKeys.themeMode, value);
  }

  Locale get locale {
    final saved = _prefs.getString(StorageKeys.languagePref);
    final code = saved ?? PlatformDispatcher.instance.locale.languageCode;
    return switch (code) {
      'he' => const Locale('he'),
      'ar' => const Locale('ar'),
      _ => const Locale('en'),
    };
  }

  Future<void> setLocaleCode(String languageCode) async {
    const allowed = {'en', 'he', 'ar'};
    final normalized = allowed.contains(languageCode) ? languageCode : 'en';
    await _prefs.setString(StorageKeys.languagePref, normalized);
  }

  bool get onboardingSeen =>
      _prefs.getBool(StorageKeys.onboardingSeen) ?? false;

  Future<void> setOnboardingSeen(bool seen) =>
      _prefs.setBool(StorageKeys.onboardingSeen, seen);

  bool get biometricEnabled =>
      _prefs.getBool(StorageKeys.biometricEnabled) ?? false;

  Future<void> setBiometricEnabled(bool enabled) =>
      _prefs.setBool(StorageKeys.biometricEnabled, enabled);
}
