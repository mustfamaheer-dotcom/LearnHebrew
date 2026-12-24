import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_environment.dart';
import 'core/providers/core_providers.dart';
import 'core/storage/preferences_store.dart';
import 'core/storage/secure_token_store.dart';
import 'core/utils/israel_time.dart';

/// Shared application bootstrap invoked by `main_dev.dart`,
/// `main_staging.dart`, `main_prod.dart`, and `main.dart`.
Future<void> bootstrap(AppEnvironment environment) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enable edge-to-edge transparent system bars on Android & iOS.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Initialize IANA `Asia/Jerusalem` timezone database synchronously.
  IsraelTime.ensureInitialized();

  // Pre-warm non-sensitive preferences and hardware-backed token store.
  final prefs = await SharedPreferences.getInstance();
  final preferencesStore = PreferencesStore(prefs);
  final tokenStore = SecureTokenStore();
  await tokenStore.initialize(prefs);

  runApp(
    ProviderScope(
      overrides: [
        appEnvironmentProvider.overrideWithValue(environment),
        preferencesStoreProvider.overrideWithValue(preferencesStore),
        secureTokenStoreProvider.overrideWithValue(tokenStore),
      ],
      child: const EngrewApp(),
    ),
  );
}
