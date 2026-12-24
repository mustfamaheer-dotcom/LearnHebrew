import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/providers/auth_controller.dart';

final class TeacherLessonItem {
  const TeacherLessonItem({
    required this.id,
    required this.studentName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
    this.attendanceStatus,
    this.zoomLink,
  });

  final String id;
  final String studentName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String status;
  final String? attendanceStatus;
  final String? zoomLink;

  factory TeacherLessonItem.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final u = student['user'] is Map<String, dynamic>
        ? student['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final name = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
    return TeacherLessonItem(
      id: (json['id'] ?? '').toString(),
      studentName: name.isEmpty ? 'Student' : name,
      scheduledAt:
          DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      status: (json['status'] ?? 'SCHEDULED').toString(),
      attendanceStatus: json['attendanceStatus']?.toString(),
      zoomLink: json['zoomLink']?.toString(),
    );
  }
}

final class TeacherSlotItem {
  const TeacherSlotItem({
    required this.id,
    required this.startTime,
    required this.isBooked,
    this.date,
    this.dayOfWeek = 0,
  });

  final String id;
  final String startTime;
  final bool isBooked;
  final DateTime? date;
  final int dayOfWeek;

  factory TeacherSlotItem.fromJson(Map<String, dynamic> json) {
    return TeacherSlotItem(
      id: (json['id'] ?? '').toString(),
      startTime: (json['startTime'] ?? '09:00').toString(),
      isBooked: json['isBooked'] == true,
      date: json['date'] is String
          ? DateTime.tryParse(json['date'] as String)
          : null,
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt() ?? 0,
    );
  }
}

final class TeacherCalendarData {
  const TeacherCalendarData({
    required this.lessons,
    required this.slots,
    this.defaultZoomLink,
  });

  final List<TeacherLessonItem> lessons;
  final List<TeacherSlotItem> slots;
  final String? defaultZoomLink;
}

final class TeacherStudentRow {
  const TeacherStudentRow({
    required this.id,
    required this.name,
    required this.levelCode,
    required this.lessonsCount,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String levelCode;
  final int lessonsCount;
  final String? avatarUrl;

  factory TeacherStudentRow.fromJson(Map<String, dynamic> json) {
    final u = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final levelModel = json['levelModel'] is Map<String, dynamic>
        ? json['levelModel'] as Map<String, dynamic>
        : null;
    final name = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
    return TeacherStudentRow(
      id: (json['id'] ?? '').toString(),
      name: name.isEmpty ? 'Student' : name,
      levelCode: (levelModel?['code'] ?? json['level'] ?? 'A1').toString(),
      lessonsCount:
          ((json['completedLessons'] ??
                      json['totalLessons'] ??
                      (json['_count'] is Map
                          ? (json['_count'] as Map)['lessons']
                          : 0))
                  as num?)
              ?.toInt() ??
          0,
      avatarUrl: u['avatarUrl']?.toString(),
    );
  }
}

class TeacherWorkspaceRepository {
  const TeacherWorkspaceRepository(this._dio);

  final Dio _dio;

  Future<TeacherCalendarData> fetchCalendar(String teacherOrUserId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.teacherCalendar(teacherOrUserId),
      );
      final data = response.data ?? const <String, dynamic>{};
      final rawLessons = data['lessons'];
      final rawSlots = data['slots'];
      return TeacherCalendarData(
        lessons: rawLessons is List
            ? rawLessons
                  .whereType<Map<String, dynamic>>()
                  .map(TeacherLessonItem.fromJson)
                  .toList(growable: false)
            : const [],
        slots: rawSlots is List
            ? rawSlots
                  .whereType<Map<String, dynamic>>()
                  .map(TeacherSlotItem.fromJson)
                  .toList(growable: false)
            : const [],
        defaultZoomLink: data['defaultZoomLink']?.toString(),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<TeacherStudentRow>> fetchStudents(String teacherOrUserId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.teacherStudents(teacherOrUserId),
      );
      final raw = response.data?['students'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(TeacherStudentRow.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> markAttendance({
    required String lessonId,
    required String status,
  }) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.lessonAttendance(lessonId),
        data: {'attendanceStatus': status},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> completeLesson(String lessonId) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.completeLesson(lessonId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteSlot({
    required String teacherOrUserId,
    required String slotId,
  }) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.teacherSlotById(teacherOrUserId, slotId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

final teacherWorkspaceRepositoryProvider = Provider<TeacherWorkspaceRepository>(
  (ref) {
    return TeacherWorkspaceRepository(ref.watch(dioProvider));
  },
);

final teacherCalendarProvider = FutureProvider.autoDispose<TeacherCalendarData>(
  (ref) async {
    final auth = ref.watch(authControllerProvider);
    if (auth is! AuthAuthenticated) {
      return const TeacherCalendarData(lessons: [], slots: []);
    }
    return ref
        .read(teacherWorkspaceRepositoryProvider)
        .fetchCalendar(auth.user.teacherProfileId ?? auth.user.id);
  },
);

final teacherStudentsProvider =
    FutureProvider.autoDispose<List<TeacherStudentRow>>((ref) async {
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref
          .read(teacherWorkspaceRepositoryProvider)
          .fetchStudents(auth.user.teacherProfileId ?? auth.user.id);
    });
