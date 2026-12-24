/// Storage keys for `SecureTokenStore` (Keychain/Keystore) and
/// `PreferencesStore` (non-sensitive UI preferences only).
abstract final class StorageKeys {
  // Secure storage (hardware-backed encrypted store)
  static const String accessToken = 'engrew_access_token';
  static const String refreshToken = 'engrew_refresh_token';
  static const String activeUserId = 'engrew_active_user_id';
  static const String parentRootUserId = 'engrew_parent_root_user_id';
  static const String pushDeviceToken = 'engrew_push_device_token';

  // SharedPreferences (non-sensitive UI flags ONLY)
  static const String firstInstallCompleted = 'engrew_first_install_completed';
  static const String themeMode = 'engrew_theme_mode';
  static const String languagePref = 'engrew_language_pref';
  static const String onboardingSeen = 'engrew_onboarding_seen';
  static const String biometricEnabled = 'engrew_biometric_enabled';
}
