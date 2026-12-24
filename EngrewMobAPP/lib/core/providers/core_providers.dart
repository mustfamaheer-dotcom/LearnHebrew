import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_environment.dart';
import '../network/dio_client.dart';
import '../storage/database/app_database.dart';
import '../storage/preferences_store.dart';
import '../storage/secure_token_store.dart';

/// Overridden in `bootstrap.dart` with the active flavor environment.
final appEnvironmentProvider = Provider<AppEnvironment>((ref) {
  throw UnimplementedError('appEnvironmentProvider must be overridden.');
});

/// Overridden in `bootstrap.dart` after initializing [PreferencesStore].
final preferencesStoreProvider = Provider<PreferencesStore>((ref) {
  throw UnimplementedError('preferencesStoreProvider must be overridden.');
});

/// Overridden in `bootstrap.dart` after initializing [SecureTokenStore].
final secureTokenStoreProvider = Provider<SecureTokenStore>((ref) {
  throw UnimplementedError('secureTokenStoreProvider must be overridden.');
});

/// Shared Drift SQLite cache database disposed when root scope terminates.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Centralized Dio HTTP client with serialized JWT refresh rotation.
final dioProvider = Provider<Dio>((ref) {
  final env = ref.watch(appEnvironmentProvider);
  final tokenStore = ref.watch(secureTokenStoreProvider);
  return DioClientFactory.create(environment: env, tokenStore: tokenStore);
});

/// Reactive app [ThemeMode] persisted in [PreferencesStore].
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(preferencesStoreProvider).themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(preferencesStoreProvider).setThemeMode(mode);
  }
}

/// Reactive trilingual [Locale] (`en`, `he`, `ar`) persisted in [PreferencesStore].
final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => ref.read(preferencesStoreProvider).locale;

  Future<void> setLocaleCode(String languageCode) async {
    final next = switch (languageCode) {
      'he' => const Locale('he'),
      'ar' => const Locale('ar'),
      _ => const Locale('en'),
    };
    state = next;
    await ref.read(preferencesStoreProvider).setLocaleCode(next.languageCode);
  }
}
