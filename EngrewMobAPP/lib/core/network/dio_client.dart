import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_environment.dart';
import '../storage/secure_token_store.dart';
import 'auth_queued_interceptor.dart';
import 'get_cache_interceptor.dart';

/// Factory for the centralized Engrew API [Dio] client.
class DioClientFactory {
  const DioClientFactory._();

  static BaseOptions _baseOptions(AppEnvironment env) {
    return BaseOptions(
      baseUrl: env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );
  }

  static Dio create({
    required AppEnvironment environment,
    required SecureTokenStore tokenStore,
    SessionExpiredCallback? onSessionExpired,
  }) {
    final options = _baseOptions(environment);
    final dio = Dio(options);
    final refreshDio = Dio(options);

    dio.interceptors.add(
      AuthQueuedInterceptor(
        tokenStore: tokenStore,
        refreshDio: refreshDio,
        retryDio: dio,
        onSessionExpired: onSessionExpired,
      ),
    );
    dio.interceptors.add(GetCacheInterceptor());

    if (environment.enableNetworkLogs && kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: false, // Never log passwords or Base64 avatars
          responseBody: false,
          requestHeader: false, // Never log Authorization Bearer headers
          responseHeader: false,
          error: true,
        ),
      );
    }

    return dio;
  }
}
