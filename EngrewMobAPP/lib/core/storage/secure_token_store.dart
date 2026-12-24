import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/storage_keys.dart';

/// Session token bundle stored inside hardware-backed Keychain / Keystore.
final class AuthTokenBundle {
  const AuthTokenBundle({
    required this.accessToken,
    required this.refreshToken,
    this.activeUserId,
    this.parentRootUserId,
  });

  final String accessToken;
  final String refreshToken;
  final String? activeUserId;
  final String? parentRootUserId;
}

/// Hardware-backed token store using iOS Keychain (`first_unlock_this_device`)
/// and Android Keystore-backed encrypted preferences.
///
/// Clears orphaned iOS Keychain entries on fresh app reinstall by tracking
/// [StorageKeys.firstInstallCompleted] in [SharedPreferences].
class SecureTokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
            aOptions: AndroidOptions(),
          );

  final FlutterSecureStorage _storage;

  String? _cachedAccessToken;
  String? _cachedRefreshToken;
  String? _cachedActiveUserId;
  String? _cachedParentRootUserId;

  String? get accessToken => _cachedAccessToken;
  String? get refreshToken => _cachedRefreshToken;
  String? get activeUserId => _cachedActiveUserId;
  String? get parentRootUserId => _cachedParentRootUserId;

  /// Must be awaited during bootstrap before building authenticated routers.
  Future<void> initialize(SharedPreferences prefs) async {
    final alreadyInstalled =
        prefs.getBool(StorageKeys.firstInstallCompleted) ?? false;
    if (!alreadyInstalled) {
      await clear();
      await prefs.setBool(StorageKeys.firstInstallCompleted, true);
      return;
    }

    _cachedAccessToken = await _storage.read(key: StorageKeys.accessToken);
    _cachedRefreshToken = await _storage.read(key: StorageKeys.refreshToken);
    _cachedActiveUserId = await _storage.read(key: StorageKeys.activeUserId);
    _cachedParentRootUserId = await _storage.read(
      key: StorageKeys.parentRootUserId,
    );
  }

  Future<void> saveTokens(AuthTokenBundle bundle) async {
    _cachedAccessToken = bundle.accessToken;
    _cachedRefreshToken = bundle.refreshToken;
    _cachedActiveUserId = bundle.activeUserId;
    _cachedParentRootUserId = bundle.parentRootUserId;

    await Future.wait([
      _storage.write(key: StorageKeys.accessToken, value: bundle.accessToken),
      _storage.write(key: StorageKeys.refreshToken, value: bundle.refreshToken),
      if (bundle.activeUserId != null)
        _storage.write(
          key: StorageKeys.activeUserId,
          value: bundle.activeUserId,
        )
      else
        _storage.delete(key: StorageKeys.activeUserId),
      if (bundle.parentRootUserId != null)
        _storage.write(
          key: StorageKeys.parentRootUserId,
          value: bundle.parentRootUserId,
        )
      else
        _storage.delete(key: StorageKeys.parentRootUserId),
    ]);
  }

  Future<void> savePushDeviceToken(String token) async {
    await _storage.write(key: StorageKeys.pushDeviceToken, value: token);
  }

  Future<String?> readPushDeviceToken() =>
      _storage.read(key: StorageKeys.pushDeviceToken);

  Future<void> clear() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    _cachedActiveUserId = null;
    _cachedParentRootUserId = null;
    await _storage.deleteAll();
  }
}
