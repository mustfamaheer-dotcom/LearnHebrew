import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/cache_for_extension.dart';
import '../../../core/providers/core_providers.dart';

final class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.category,
    required this.titleEn,
    required this.bodyEn,
    required this.isRead,
    required this.createdAt,
    this.priority = 'NORMAL',
    this.titleHe,
    this.bodyHe,
    this.actionUrl,
  });

  final String id;
  final String category;
  final String priority;
  final String titleEn;
  final String bodyEn;
  final String? titleHe;
  final String? bodyHe;
  final String? actionUrl;
  final bool isRead;
  final DateTime createdAt;

  bool get isUrgent =>
      priority.toUpperCase() == 'URGENT' ||
      category.toUpperCase() == 'REMINDER';

  String localizedTitle(String languageCode) =>
      languageCode == 'he' && (titleHe ?? '').isNotEmpty ? titleHe! : titleEn;

  String localizedBody(String languageCode) =>
      languageCode == 'he' && (bodyHe ?? '').isNotEmpty ? bodyHe! : bodyEn;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'SYSTEM').toString(),
      priority: (json['priority'] ?? 'NORMAL').toString(),
      titleEn: (json['titleEn'] ?? json['title'] ?? 'Notification').toString(),
      bodyEn: (json['bodyEn'] ?? json['body'] ?? '').toString(),
      titleHe: json['titleHe']?.toString(),
      bodyHe: json['bodyHe']?.toString(),
      actionUrl: json['actionUrl']?.toString(),
      isRead: json['isRead'] == true,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

final class NotificationInboxData {
  const NotificationInboxData({required this.items, required this.unreadCount});

  final List<NotificationItem> items;
  final int unreadCount;
}

class NotificationsRepository {
  const NotificationsRepository(this._dio);

  final Dio _dio;

  Future<NotificationInboxData> fetchInbox({bool unreadOnly = false}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.notifications,
        queryParameters: {if (unreadOnly) 'unread': 'true', 'limit': 50},
      );
      final raw = response.data?['notifications'];
      final items = raw is List
          ? raw
                .whereType<Map<String, dynamic>>()
                .map(NotificationItem.fromJson)
                .toList(growable: false)
          : const <NotificationItem>[];
      return NotificationInboxData(
        items: items,
        unreadCount: (response.data?['unreadCount'] as num?)?.toInt() ?? 0,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> markRead(String id) async {
    try {
      await _dio.patch<Map<String, dynamic>>(ApiEndpoints.notificationRead(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _dio.patch<Map<String, dynamic>>(ApiEndpoints.notificationsReadAll);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteNotification(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.notificationById(id),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> clearRead() async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.notificationsClearRead,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

/// Foreground Server-Sent Events (SSE) client connecting with standard
/// `Authorization: Bearer` headers — completely eliminating the web app's
/// `?token=<jwt>` query-string leak!
class SseNotificationClient {
  SseNotificationClient(this._dio);

  final Dio _dio;
  CancelToken? _cancelToken;

  Stream<NotificationItem> connect() async* {
    disconnect();
    _cancelToken = CancelToken();

    final response = await _dio.get<ResponseBody>(
      ApiEndpoints.notificationsStream,
      options: Options(
        responseType: ResponseType.stream,
        headers: const {'Accept': 'text/event-stream'},
        receiveTimeout: const Duration(hours: 1),
      ),
      cancelToken: _cancelToken,
    );

    final body = response.data;
    if (body == null) return;

    var currentEvent = '';
    final buffer = StringBuffer();

    await for (final chunk
        in body.stream
            .cast<List<int>>()
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      if (chunk.startsWith('event:')) {
        currentEvent = chunk.substring(6).trim();
      } else if (chunk.startsWith('data:')) {
        buffer.write(chunk.substring(5).trim());
      } else if (chunk.isEmpty && buffer.isNotEmpty) {
        final rawData = buffer.toString();
        buffer.clear();
        if (currentEvent == 'notification') {
          try {
            final decoded = jsonDecode(rawData);
            if (decoded is Map<String, dynamic>) {
              yield NotificationItem.fromJson(decoded);
            }
          } on FormatException {
            // Ignore malformed keep-alive or partial event frames.
          }
        }
        currentEvent = '';
      }
    }
  }

  void disconnect() {
    _cancelToken?.cancel('SSE closed');
    _cancelToken = null;
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepository(ref.watch(dioProvider));
});

final notificationsInboxProvider =
    FutureProvider.autoDispose<NotificationInboxData>((ref) {
      ref.cacheFor(const Duration(minutes: 1));
      return ref.read(notificationsRepositoryProvider).fetchInbox();
    });
