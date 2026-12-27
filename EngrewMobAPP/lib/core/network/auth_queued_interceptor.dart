import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../storage/secure_token_store.dart';

typedef SessionExpiredCallback = Future<void> Function();

/// Serialized JWT refresh interceptor using Dio's [QueuedInterceptorsWrapper].
///
/// Guarantees that when multiple parallel requests receive `401 Unauthorized`
/// simultaneously, only ONE `POST /auth/refresh` call executes, and every
/// queued request retries with the newly rotated access token.
class AuthQueuedInterceptor extends QueuedInterceptorsWrapper {
  AuthQueuedInterceptor({
    required this._tokenStore,
    required this._refreshDio,
    required this._retryDio,
    this._onSessionExpired,
  });

  final SecureTokenStore _tokenStore;
  final Dio _refreshDio;
  final Dio _retryDio;
  final SessionExpiredCallback? _onSessionExpired;

  static const Set<String> _skipRefreshPaths = {
    ApiEndpoints.login,
    ApiEndpoints.refresh,
    ApiEndpoints.logout,
  };

  static bool _isExpiringSoon(String jwt, {int thresholdSeconds = 45}) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return false;
      final normalized = base64Url.normalize(parts[1]);
      final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (payload is! Map<String, dynamic>) return false;
      final exp = payload['exp'];
      if (exp is! num) return false;
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return exp.toInt() - nowSec < thresholdSeconds;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    var token = _tokenStore.accessToken;
    if (token != null &&
        token.isNotEmpty &&
        !options.headers.containsKey('Authorization')) {
      // Proactively refresh access token if expiring within 45s to avoid wasted 401 RTTs
      if (!_shouldSkipRefresh(options.path) && _isExpiringSoon(token)) {
        final refresh = _tokenStore.refreshToken;
        if (refresh != null && refresh.isNotEmpty) {
          try {
            final response = await _refreshDio.post<Map<String, dynamic>>(
              ApiEndpoints.refresh,
              data: {'refreshToken': refresh},
            );
            final data = response.data;
            final newAccess = data?['accessToken']?.toString();
            final newRefresh = data?['refreshToken']?.toString() ?? refresh;
            if (newAccess != null && newAccess.isNotEmpty) {
              await _tokenStore.saveTokens(
                AuthTokenBundle(
                  accessToken: newAccess,
                  refreshToken: newRefresh,
                  activeUserId: _tokenStore.activeUserId,
                  parentRootUserId: _tokenStore.parentRootUserId,
                ),
              );
              token = newAccess;
            }
          } catch (_) {
            // Fall through; onError will handle 401 cleanly if token is truly expired
          }
        }
      }
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final alreadyRetried = err.requestOptions.extra['retried_auth'] == true;

    if (statusCode != 401 || alreadyRetried || _shouldSkipRefresh(path)) {
      return handler.next(err);
    }

    final currentAccessToken = _tokenStore.accessToken;
    final failedAuthHeader = err.requestOptions.headers['Authorization']
        ?.toString();
    final failedToken = failedAuthHeader?.startsWith('Bearer ') == true
        ? failedAuthHeader!.substring(7)
        : null;

    // If an earlier queued request already rotated the token, retry immediately.
    if (currentAccessToken != null &&
        currentAccessToken.isNotEmpty &&
        failedToken != null &&
        failedToken != currentAccessToken) {
      return _retryRequest(err.requestOptions, currentAccessToken, handler);
    }

    final refreshToken = _tokenStore.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      await _expireSession();
      return handler.next(err);
    }

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refreshToken': refreshToken},
      );

      final data = response.data;
      final newAccess = data?['accessToken']?.toString();
      final newRefresh = data?['refreshToken']?.toString() ?? refreshToken;

      if (newAccess == null || newAccess.isEmpty) {
        await _expireSession();
        return handler.next(err);
      }

      await _tokenStore.saveTokens(
        AuthTokenBundle(
          accessToken: newAccess,
          refreshToken: newRefresh,
          activeUserId: _tokenStore.activeUserId,
          parentRootUserId: _tokenStore.parentRootUserId,
        ),
      );

      return await _retryRequest(err.requestOptions, newAccess, handler);
    } on DioException {
      await _expireSession();
      return handler.next(err);
    }
  }

  bool _shouldSkipRefresh(String path) {
    if (_skipRefreshPaths.contains(path)) return true;
    return path.startsWith('/review-links/') ||
        path.startsWith('/placement-test/');
  }

  Future<void> _retryRequest(
    RequestOptions requestOptions,
    String newAccessToken,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      final options = requestOptions.copyWith(
        headers: {
          ...requestOptions.headers,
          'Authorization': 'Bearer $newAccessToken',
        },
        extra: {...requestOptions.extra, 'retried_auth': true},
      );
      final response = await _retryDio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<void> _expireSession() async {
    await _tokenStore.clear();
    await _onSessionExpired?.call();
  }
}
