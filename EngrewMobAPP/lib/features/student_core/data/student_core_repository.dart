import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/storage/database/app_database.dart';
import '../domain/entities/student_models.dart';

/// Repository for Student Dashboard, Lessons, Wallet Ledger, and Booking.
///
/// NOTE: Always passes `studentOrUserId` UUID (never literal `'me'`) because
/// backend `students.router.ts` enforces `validateUuidParam('id')`.
class StudentCoreRepository {
  const StudentCoreRepository({required this._dio, required this._database});

  final Dio _dio;
  final AppDatabase _database;

  Future<StudentDashboardData> fetchDashboard(String studentOrUserId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.studentDashboard(studentOrUserId),
      );
      final data = response.data;
      if (data == null) {
        throw const ServerFailure(message: 'Empty dashboard response.');
      }
      unawaited(
        _database.upsertDashboardCache(
          ownerUserId: studentOrUserId,
          cacheKey: 'home',
          payloadJson: jsonEncode(data),
        ),
      );
      return StudentDashboardData.fromJson(data);
    } on DioException catch (error) {
      final cached = await _database.readDashboardCache(
        ownerUserId: studentOrUserId,
        cacheKey: 'home',
      );
      if (cached != null) {
        final decoded = jsonDecode(cached.payloadJson);
        if (decoded is Map<String, dynamic>) {
          return StudentDashboardData.fromJson(decoded, fromCache: true);
        }
      }
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<LessonSummary>> fetchLessons(String studentOrUserId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.studentLessons(studentOrUserId),
      );
      final raw = response.data?['lessons'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(LessonSummary.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<WalletOverview> fetchTransactions(String studentOrUserId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.studentTransactions(studentOrUserId),
      );
      final data = response.data;
      if (data == null) {
        return const WalletOverview(
          deposited: 0,
          spent: 0,
          refunded: 0,
          transactions: [],
        );
      }
      return WalletOverview.fromJson(data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<TeacherOpenSlot>> fetchOpenTeacherSlots() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.teachers,
      );
      final rawTeachers = response.data?['teachers'];
      if (rawTeachers is! List) return const [];

      final slots = <TeacherOpenSlot>[];
      for (final item in rawTeachers.whereType<Map<String, dynamic>>()) {
        final teacherId = (item['id'] ?? '').toString();
        final user = item['user'] is Map<String, dynamic>
            ? item['user'] as Map<String, dynamic>
            : const <String, dynamic>{};
        final name = '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'
            .trim();
        final avatar = user['avatarUrl']?.toString();
        final rawSlots = item['timeSlots'];
        if (rawSlots is! List) continue;
        for (final s in rawSlots.whereType<Map<String, dynamic>>()) {
          if (s['isAvailable'] == false || s['isBooked'] == true) continue;
          slots.add(
            TeacherOpenSlot(
              id: (s['id'] ?? '').toString(),
              teacherId: teacherId,
              teacherName: name.isEmpty ? 'Teacher' : name,
              teacherAvatarUrl: avatar,
              startTime: (s['startTime'] ?? '09:00').toString(),
              dayOfWeek: (s['dayOfWeek'] as num?)?.toInt() ?? 0,
              date: s['date'] is String
                  ? DateTime.tryParse(s['date'] as String)
                  : null,
            ),
          );
        }
      }
      slots.sort((a, b) {
        final cmpDate = (a.date ?? DateTime(2099)).compareTo(
          b.date ?? DateTime(2099),
        );
        if (cmpDate != 0) return cmpDate;
        return a.startTime.compareTo(b.startTime);
      });
      return slots;
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<LessonSummary> bookOneTimeLesson({
    required String studentId,
    required String teacherId,
    required DateTime scheduledAtUtc,
    required int durationMinutes,
    String? timeSlotId,
    String? sessionTypeId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lessons,
        data: {
          'studentId': studentId,
          'teacherId': teacherId,
          'scheduledAt': scheduledAtUtc.toUtc().toIso8601String(),
          'durationMinutes': durationMinutes,
          if (timeSlotId != null) 'timeSlotId': timeSlotId,
          if (sessionTypeId != null && sessionTypeId.isNotEmpty)
            'sessionTypeId': sessionTypeId,
          'lessonType': 'ONE_TIME',
        },
      );
      final raw = response.data?['lesson'];
      if (raw is Map<String, dynamic>) {
        return LessonSummary.fromJson(raw);
      }
      throw const ServerFailure(message: 'Lesson booking response incomplete.');
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> cancelLesson({required String lessonId, String? reason}) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.lessonById(lessonId),
        data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}
