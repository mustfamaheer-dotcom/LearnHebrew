import 'package:dio/dio.dart';

/// Fast short-TTL in-memory GET response cache with automatic mutation busting.
///
/// Prevents redundant network round-trips when screens or widgets request the
/// same GET endpoint within a short window, and immediately invalidates cached
/// GET entries whenever any `POST`/`PATCH`/`PUT`/`DELETE` completes so users
/// always see fresh post-action state.
class GetCacheInterceptor extends Interceptor {
  GetCacheInterceptor({
    this.ttl = const Duration(seconds: 15),
    this.maxEntries = 80,
  });

  final Duration ttl;
  final int maxEntries;

  final Map<String, _CachedResponse> _cache = <String, _CachedResponse>{};

  String _cacheKey(RequestOptions options) {
    final auth = options.headers['Authorization']?.toString() ?? '';
    final authSig = auth.length > 16 ? auth.substring(auth.length - 16) : auth;
    return '$authSig|${options.uri}';
  }

  bool _isMutation(String method) {
    final upper = method.toUpperCase();
    return upper == 'POST' ||
        upper == 'PUT' ||
        upper == 'PATCH' ||
        upper == 'DELETE';
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method.toUpperCase() != 'GET' ||
        options.extra['no_cache'] == true) {
      return handler.next(options);
    }

    final key = _cacheKey(options);
    final hit = _cache[key];
    if (hit != null) {
      if (DateTime.now().isBefore(hit.expiresAt)) {
        return handler.resolve(
          Response<dynamic>(
            requestOptions: options,
            data: hit.data,
            statusCode: hit.statusCode,
            headers: hit.headers,
          ),
        );
      }
      _cache.remove(key);
    }

    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final method = response.requestOptions.method;
    if (_isMutation(method)) {
      _cache.clear();
      return handler.next(response);
    }

    if (method.toUpperCase() == 'GET' &&
        response.statusCode != null &&
        response.statusCode! >= 200 &&
        response.statusCode! < 300 &&
        response.requestOptions.extra['no_cache'] != true) {
      final key = _cacheKey(response.requestOptions);
      if (_cache.length >= maxEntries && !_cache.containsKey(key)) {
        _cache.remove(_cache.keys.first);
      }
      _cache[key] = _CachedResponse(
        data: response.data,
        statusCode: response.statusCode,
        headers: response.headers,
        expiresAt: DateTime.now().add(ttl),
      );
    }

    handler.next(response);
  }
}

final class _CachedResponse {
  const _CachedResponse({
    required this.data,
    required this.statusCode,
    required this.headers,
    required this.expiresAt,
  });

  final dynamic data;
  final int? statusCode;
  final Headers headers;
  final DateTime expiresAt;
}
