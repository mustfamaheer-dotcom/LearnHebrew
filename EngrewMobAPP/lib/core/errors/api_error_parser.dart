import 'package:dio/dio.dart';

import 'app_failure.dart';

/// Normalizes inconsistent backend error payloads (`{ error }` vs `{ message }`,
/// Zod `details[]`, and `429` account lockout metadata) into a typed [AppFailure].
abstract final class ApiErrorParser {
  static AppFailure fromDioException(DioException error) {
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => const TimeoutFailure(),
      DioExceptionType.connectionError => const NetworkFailure(),
      DioExceptionType.cancel => const UnknownFailure(
        message: 'Request was cancelled.',
      ),
      DioExceptionType.badCertificate => const NetworkFailure(
        message: 'Secure connection could not be verified.',
      ),
      DioExceptionType.badResponse => fromResponse(
        statusCode: error.response?.statusCode,
        data: error.response?.data,
        headers: error.response?.headers,
      ),
      DioExceptionType.unknown => const UnknownFailure(
        message: 'Unable to reach Engrew servers.',
      ),
    };
  }

  static AppFailure fromResponse({
    required int? statusCode,
    required dynamic data,
    Headers? headers,
  }) {
    final map = data is Map<String, dynamic>
        ? data
        : (data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{});

    final rawMessage = (map['error'] ?? map['message'])?.toString().trim();
    final message = (rawMessage != null && rawMessage.isNotEmpty)
        ? rawMessage
        : 'Unexpected server response.';

    return switch (statusCode) {
      400 => ValidationFailure(
        message: message,
        fieldErrors: _extractFieldErrors(map['details']),
      ),
      401 => UnauthorizedFailure(
        message: message,
        remainingAttempts: _asInt(map['remainingAttempts']),
      ),
      403 => ForbiddenFailure(message: message),
      404 => NotFoundFailure(message: message),
      409 => ConflictFailure(message: message),
      429 => LockoutFailure(
        message: message,
        retryAfterSeconds:
            _asInt(map['retryAfterSeconds']) ??
            _asInt(headers?.value('retry-after')) ??
            0,
        lockedUntil: _parseDateTime(map['lockedUntil']),
      ),
      final code when code != null && code >= 500 => ServerFailure(
        message: rawMessage != null && rawMessage.isNotEmpty
            ? rawMessage
            : 'A server error occurred. Please try again later.',
        statusCode: code,
      ),
      _ => UnknownFailure(message: message),
    };
  }

  static Map<String, String> _extractFieldErrors(dynamic details) {
    final result = <String, String>{};
    if (details is List) {
      for (final item in details) {
        if (item is Map) {
          final path = item['path']?.toString();
          final msg = item['message']?.toString();
          if (path != null &&
              path.isNotEmpty &&
              msg != null &&
              msg.isNotEmpty) {
            result[path] = msg;
          }
        }
      }
    }
    return result;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
