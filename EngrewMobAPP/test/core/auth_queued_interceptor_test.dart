import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:engrew_mob_app/core/constants/api_endpoints.dart';
import 'package:engrew_mob_app/core/network/auth_queued_interceptor.dart';
import 'package:engrew_mob_app/core/storage/secure_token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTokenStore extends Mock implements SecureTokenStore {}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
}

ResponseBody _jsonBody(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  setUpAll(
    () => registerFallbackValue(
      const AuthTokenBundle(accessToken: '', refreshToken: ''),
    ),
  );

  test(
    'serializes concurrent 401 refreshes into exactly one /auth/refresh call',
    () async {
      final tokenStore = _MockTokenStore();
      var currentAccess = 'expired-token';
      var currentRefresh = 'refresh-1';
      var refreshCallCount = 0;

      when(() => tokenStore.accessToken).thenAnswer((_) => currentAccess);
      when(() => tokenStore.refreshToken).thenAnswer((_) => currentRefresh);
      when(() => tokenStore.activeUserId).thenReturn('u-1');
      when(() => tokenStore.parentRootUserId).thenReturn(null);
      when(() => tokenStore.saveTokens(any())).thenAnswer((inv) async {
        final b = inv.positionalArguments.first as AuthTokenBundle;
        currentAccess = b.accessToken;
        currentRefresh = b.refreshToken;
      });

      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'));
      refreshDio.httpClientAdapter = _StubAdapter((options) async {
        expect(options.path, ApiEndpoints.refresh);
        refreshCallCount++;
        await Future<void>.delayed(const Duration(milliseconds: 25));
        return _jsonBody({
          'accessToken': 'fresh-token',
          'refreshToken': 'refresh-2',
        }, 200);
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        final auth = options.headers['Authorization'];
        if (auth == 'Bearer fresh-token') {
          return _jsonBody({'ok': true, 'path': options.path}, 200);
        }
        return _jsonBody({'error': 'Token expired'}, 401);
      });

      dio.interceptors.add(
        AuthQueuedInterceptor(
          tokenStore: tokenStore,
          refreshDio: refreshDio,
          retryDio: dio,
        ),
      );

      final responses = await Future.wait([
        dio.get<Map<String, dynamic>>('/students/1/dashboard'),
        dio.get<Map<String, dynamic>>('/notifications'),
        dio.get<Map<String, dynamic>>('/store/my-coins'),
      ]);

      expect(refreshCallCount, 1);
      expect(responses.every((r) => r.statusCode == 200), isTrue);
      verify(() => tokenStore.saveTokens(any())).called(1);
    },
  );
}
