import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/cache_for_extension.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/providers/auth_controller.dart';

/// Standard 25-minute teacher availability slots matching web `TeacherDashboard.tsx`.
const List<({String start, String end})> kTeacherAvailabilitySlots25 = [
  (start: '08:00', end: '08:25'),
  (start: '08:30', end: '08:55'),
  (start: '09:00', end: '09:25'),
  (start: '09:30', end: '09:55'),
  (start: '10:00', end: '10:25'),
  (start: '10:30', end: '10:55'),
  (start: '11:00', end: '11:25'),
  (start: '11:30', end: '11:55'),
  (start: '12:00', end: '12:25'),
  (start: '12:30', end: '12:55'),
  (start: '13:00', end: '13:25'),
  (start: '13:30', end: '13:55'),
  (start: '14:00', end: '14:25'),
  (start: '14:30', end: '14:55'),
  (start: '15:00', end: '15:25'),
  (start: '15:30', end: '15:55'),
  (start: '16:00', end: '16:25'),
  (start: '16:30', end: '16:55'),
  (start: '17:00', end: '17:25'),
  (start: '17:30', end: '17:55'),
  (start: '18:00', end: '18:25'),
  (start: '18:30', end: '18:55'),
  (start: '19:00', end: '19:25'),
  (start: '19:30', end: '19:55'),
  (start: '20:00', end: '20:25'),
  (start: '20:30', end: '20:55'),
  (start: '21:00', end: '21:25'),
  (start: '21:30', end: '21:55'),
];

final class TeacherLessonItem {
  const TeacherLessonItem({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
    this.studentEmail,
    this.studentLevel,
    this.studentAvatarUrl,
    this.attendanceStatus,
    this.zoomLink,
    this.recordingUrl,
    this.teacherNotes,
    this.lessonType,
  });

  final String id;
  final String studentId;
  final String studentName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String status;
  final String? studentEmail;
  final String? studentLevel;
  final String? studentAvatarUrl;
  final String? attendanceStatus;
  final String? zoomLink;
  final String? recordingUrl;
  final String? teacherNotes;
  final String? lessonType;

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
      studentId: (student['id'] ?? json['studentId'] ?? '').toString(),
      studentName: name.isEmpty ? 'Student' : name,
      scheduledAt:
          DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      status: (json['status'] ?? 'SCHEDULED').toString(),
      studentEmail: u['email']?.toString(),
      studentLevel: student['level']?.toString(),
      studentAvatarUrl: u['avatarUrl']?.toString(),
      attendanceStatus: json['attendanceStatus']?.toString(),
      zoomLink: json['zoomLink']?.toString(),
      recordingUrl: json['recordingUrl']?.toString(),
      teacherNotes: json['teacherNotes']?.toString(),
      lessonType: json['lessonType']?.toString(),
    );
  }
}

final class TeacherSlotItem {
  const TeacherSlotItem({
    required this.id,
    required this.startTime,
    required this.isBooked,
    this.endTime,
    this.date,
    this.dayOfWeek = 0,
    this.slotType = 'REGULAR',
    this.zoomLink,
  });

  final String id;
  final String startTime;
  final String? endTime;
  final bool isBooked;
  final DateTime? date;
  final int dayOfWeek;
  final String slotType;
  final String? zoomLink;

  factory TeacherSlotItem.fromJson(Map<String, dynamic> json) {
    return TeacherSlotItem(
      id: (json['id'] ?? '').toString(),
      startTime: (json['startTime'] ?? '09:00').toString(),
      endTime: json['endTime']?.toString(),
      isBooked: json['isBooked'] == true,
      date: json['date'] is String
          ? DateTime.tryParse(json['date'] as String)
          : null,
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt() ?? 0,
      slotType: (json['slotType'] ?? 'REGULAR').toString(),
      zoomLink: json['zoomLink']?.toString(),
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
    this.email,
    this.avatarUrl,
    this.completedLessons = 0,
    this.scheduledLessons = 0,
    this.packageRemainingLessons = 0,
    this.packageTotalLessons = 0,
    this.pendingHomework = 0,
    this.homeworkTotal = 0,
    this.nextLessonDate,
    this.lastLessonDate,
    this.recentLessons = const [],
    this.recentHomeworks = const [],
  });

  final String id;
  final String name;
  final String levelCode;
  final int lessonsCount;
  final String? email;
  final String? avatarUrl;
  final int completedLessons;
  final int scheduledLessons;
  final int packageRemainingLessons;
  final int packageTotalLessons;
  final int pendingHomework;
  final int homeworkTotal;
  final DateTime? nextLessonDate;
  final DateTime? lastLessonDate;
  final List<TeacherLessonItem> recentLessons;
  final List<TeacherHomeworkItem> recentHomeworks;

  factory TeacherStudentRow.fromJson(Map<String, dynamic> json) {
    final u = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final levelModel = json['levelModel'] is Map<String, dynamic>
        ? json['levelModel'] as Map<String, dynamic>
        : null;
    final stats = json['stats'] is Map<String, dynamic>
        ? json['stats'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final name = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
    final rawLessons = json['lessons'];
    final rawHomeworks = json['homeworks'];
    final completed = (stats['completedLessons'] as num?)?.toInt() ?? 0;
    final total =
        (stats['totalLessons'] as num?)?.toInt() ??
        ((json['completedLessons'] ??
                    json['totalLessons'] ??
                    (json['_count'] is Map
                        ? (json['_count'] as Map)['lessons']
                        : 0))
                as num?)
            ?.toInt() ??
        0;

    return TeacherStudentRow(
      id: (json['id'] ?? '').toString(),
      name: name.isEmpty ? 'Student' : name,
      levelCode: (levelModel?['code'] ?? json['level'] ?? 'A1').toString(),
      lessonsCount: total,
      email: u['email']?.toString(),
      avatarUrl: u['avatarUrl']?.toString(),
      completedLessons: completed,
      scheduledLessons: (stats['scheduledLessons'] as num?)?.toInt() ?? 0,
      packageRemainingLessons:
          (stats['packageRemainingLessons'] as num?)?.toInt() ?? 0,
      packageTotalLessons: (stats['packageTotalLessons'] as num?)?.toInt() ?? 0,
      pendingHomework: (stats['pendingHomework'] as num?)?.toInt() ?? 0,
      homeworkTotal: (stats['homeworkTotal'] as num?)?.toInt() ?? 0,
      nextLessonDate: stats['nextLessonDate'] is String
          ? DateTime.tryParse(stats['nextLessonDate'] as String)
          : null,
      lastLessonDate: stats['lastLessonDate'] is String
          ? DateTime.tryParse(stats['lastLessonDate'] as String)
          : null,
      recentLessons: rawLessons is List
          ? rawLessons
                .whereType<Map<String, dynamic>>()
                .map(TeacherLessonItem.fromJson)
                .toList(growable: false)
          : const [],
      recentHomeworks: rawHomeworks is List
          ? rawHomeworks
                .whereType<Map<String, dynamic>>()
                .map(TeacherHomeworkItem.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

final class AssignableStudentOption {
  const AssignableStudentOption({
    required this.id,
    required this.name,
    required this.levelCode,
    this.email,
  });

  final String id;
  final String name;
  final String levelCode;
  final String? email;

  factory AssignableStudentOption.fromJson(Map<String, dynamic> json) {
    final u = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final levelModel = json['levelModel'] is Map<String, dynamic>
        ? json['levelModel'] as Map<String, dynamic>
        : null;
    final name = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
    return AssignableStudentOption(
      id: (json['id'] ?? '').toString(),
      name: name.isEmpty ? 'Student' : name,
      levelCode: (levelModel?['code'] ?? json['level'] ?? 'A1').toString(),
      email: u['email']?.toString(),
    );
  }
}

final class HomeworkTemplateItem {
  const HomeworkTemplateItem({
    required this.id,
    required this.title,
    required this.levelCode,
    required this.targetTrack,
    required this.questionCount,
    required this.passingPercentage,
    this.titleHe,
    this.titleAr,
    this.description,
    this.readingPassageTitle,
  });

  final String id;
  final String title;
  final String? titleHe;
  final String? titleAr;
  final String? description;
  final String? readingPassageTitle;
  final String levelCode;
  final String targetTrack;
  final int questionCount;
  final int passingPercentage;

  factory HomeworkTemplateItem.fromJson(Map<String, dynamic> json) {
    final questions = json['questions'];
    return HomeworkTemplateItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Homework Template').toString(),
      titleHe: json['titleHe']?.toString(),
      titleAr: json['titleAr']?.toString(),
      description: json['description']?.toString(),
      readingPassageTitle: json['readingPassageTitle']?.toString(),
      levelCode: (json['levelCode'] ?? 'A1').toString(),
      targetTrack: (json['targetTrack'] ?? 'ALL').toString(),
      questionCount: questions is List
          ? questions.length
          : (json['questionCount'] as num?)?.toInt() ?? 0,
      passingPercentage: (json['passingPercentage'] as num?)?.toInt() ?? 70,
    );
  }
}

final class TeacherHomeworkItem {
  const TeacherHomeworkItem({
    required this.id,
    required this.title,
    required this.status,
    required this.studentName,
    this.studentId,
    this.description,
    this.attachmentUrl,
    this.studentNote,
    this.teacherFeedback,
    this.dueDate,
    this.createdAt,
    this.scorePercentage,
    this.isInteractive = false,
  });

  final String id;
  final String title;
  final String status;
  final String studentName;
  final String? studentId;
  final String? description;
  final String? attachmentUrl;
  final String? studentNote;
  final String? teacherFeedback;
  final DateTime? dueDate;
  final DateTime? createdAt;
  final double? scorePercentage;
  final bool isInteractive;

  factory TeacherHomeworkItem.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final u = student['user'] is Map<String, dynamic>
        ? student['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final name = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
    return TeacherHomeworkItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Homework').toString(),
      status: (json['status'] ?? 'ASSIGNED').toString(),
      studentName: name.isEmpty ? 'Student' : name,
      studentId: (student['id'] ?? json['studentId'])?.toString(),
      description: json['description']?.toString(),
      attachmentUrl: json['attachmentUrl']?.toString(),
      studentNote: json['studentNote']?.toString(),
      teacherFeedback: json['teacherFeedback']?.toString(),
      dueDate: json['dueDate'] is String
          ? DateTime.tryParse(json['dueDate'] as String)
          : null,
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      scorePercentage: (json['scorePercentage'] as num?)?.toDouble(),
      isInteractive:
          json['templateId'] != null || json['isInteractive'] == true,
    );
  }
}

final class TeacherRecordedSessionItem {
  const TeacherRecordedSessionItem({
    required this.id,
    required this.title,
    required this.category,
    required this.sessionNumber,
    required this.videoUrl,
    required this.durationMinutes,
    this.titleHe,
    this.description,
    this.studentName,
    this.createdAt,
  });

  final String id;
  final String title;
  final String? titleHe;
  final String? description;
  final String category;
  final int sessionNumber;
  final String videoUrl;
  final int durationMinutes;
  final String? studentName;
  final DateTime? createdAt;

  factory TeacherRecordedSessionItem.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : null;
    final u = student?['user'] is Map<String, dynamic>
        ? student!['user'] as Map<String, dynamic>
        : null;
    final sName = u != null
        ? '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim()
        : null;
    return TeacherRecordedSessionItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Recorded Session').toString(),
      titleHe: json['titleHe']?.toString(),
      description: json['description']?.toString(),
      category: (json['category'] ?? 'General').toString(),
      sessionNumber: (json['sessionNumber'] as num?)?.toInt() ?? 1,
      videoUrl: (json['videoUrl'] ?? '').toString(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      studentName: sName != null && sName.isNotEmpty ? sName : null,
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}

final class TeacherGameItem {
  const TeacherGameItem({
    required this.id,
    required this.title,
    required this.titleHe,
    required this.gameType,
    required this.level,
    required this.pointsReward,
    required this.configJson,
    this.description,
    this.lessonId,
    this.isActive = true,
  });

  final String id;
  final String title;
  final String titleHe;
  final String? description;
  final String gameType;
  final String level;
  final int pointsReward;
  final Map<String, dynamic> configJson;
  final String? lessonId;
  final bool isActive;

  factory TeacherGameItem.fromJson(Map<String, dynamic> json) {
    return TeacherGameItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Practice Game').toString(),
      titleHe: (json['titleHe'] ?? json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      gameType: (json['gameType'] ?? 'FLASHCARD').toString(),
      level: (json['level'] ?? 'BEGINNER').toString(),
      pointsReward: (json['pointsReward'] as num?)?.toInt() ?? 20,
      configJson: json['configJson'] is Map<String, dynamic>
          ? json['configJson'] as Map<String, dynamic>
          : const <String, dynamic>{},
      lessonId: json['lessonId']?.toString(),
      isActive: json['isActive'] != false,
    );
  }
}

final class TeacherLevelExamItem {
  const TeacherLevelExamItem({
    required this.id,
    required this.title,
    required this.passingScore,
    this.levelCode,
    this.description,
  });

  final String id;
  final String title;
  final int passingScore;
  final String? levelCode;
  final String? description;

  factory TeacherLevelExamItem.fromJson(Map<String, dynamic> json) {
    final level = json['level'] is Map<String, dynamic>
        ? json['level'] as Map<String, dynamic>
        : null;
    return TeacherLevelExamItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Level Exam').toString(),
      passingScore: (json['passingScore'] as num?)?.toInt() ?? 70,
      levelCode: level?['code']?.toString() ?? json['levelCode']?.toString(),
      description: json['description']?.toString(),
    );
  }
}

class TeacherWorkspaceRepository {
  const TeacherWorkspaceRepository(this._dio);

  final Dio _dio;

  // ── Calendar & Slots ────────────────────────────────────────────────────────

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

  Future<void> updateDefaultZoomLink({
    required String teacherOrUserId,
    required String zoomLink,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.teacherZoomLink(teacherOrUserId),
        data: {'zoomLink': zoomLink.trim()},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> addSlot({
    required String teacherOrUserId,
    required int dayOfWeek,
    required String startTime,
    String? endTime,
    String? zoomLink,
    bool saveAsDefault = true,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.teacherSlots(teacherOrUserId),
        data: {
          'dayOfWeek': dayOfWeek,
          'startTime': startTime,
          if (endTime != null) 'endTime': endTime,
          if (zoomLink != null && zoomLink.trim().isNotEmpty)
            'zoomLink': zoomLink.trim(),
          'saveAsDefault': saveAsDefault,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<int> addSlotsBatch({
    required String teacherOrUserId,
    required List<int> daysOfWeek,
    required List<Map<String, String>> slots,
    String slotType = 'REGULAR',
    String? zoomLink,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.teacherSlotsBatch(teacherOrUserId),
        data: {
          'daysOfWeek': daysOfWeek,
          'slots': slots,
          'slotType': slotType,
          if (zoomLink != null && zoomLink.trim().isNotEmpty)
            'zoomLink': zoomLink.trim(),
        },
      );
      return (response.data?['addedCount'] as num?)?.toInt() ?? slots.length;
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<int> copyDaySlots({
    required String teacherOrUserId,
    required int sourceDayOfWeek,
    required List<int> targetDaysOfWeek,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.teacherSlotsCopyDay(teacherOrUserId),
        data: {
          'sourceDayOfWeek': sourceDayOfWeek,
          'targetDaysOfWeek': targetDaysOfWeek,
        },
      );
      return (response.data?['addedCount'] as num?)?.toInt() ?? 0;
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<int> clearDaySlots({
    required String teacherOrUserId,
    required int dayOfWeek,
  }) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.teacherSlotsByDay(teacherOrUserId, dayOfWeek),
      );
      return (response.data?['deletedCount'] as num?)?.toInt() ?? 0;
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

  // ── Lessons, Attendance, Notes & Recording ──────────────────────────────────

  Future<TeacherLessonItem?> fetchLessonById(String lessonId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.lessonById(lessonId),
      );
      final raw = response.data?['lesson'];
      if (raw is! Map<String, dynamic>) return null;
      return TeacherLessonItem.fromJson(raw);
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
        data: {'status': status},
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

  Future<void> updateLessonDetails({
    required String lessonId,
    String? teacherNotes,
    String? recordingUrl,
    String? zoomLink,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.lessonById(lessonId),
        data: {
          if (teacherNotes != null) 'teacherNotes': teacherNotes,
          if (recordingUrl != null) 'recordingUrl': recordingUrl,
          if (zoomLink != null) 'zoomLink': zoomLink,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Students & Level Exams ──────────────────────────────────────────────────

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

  Future<List<AssignableStudentOption>> fetchAssignableStudents() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.homeworkAssignableStudents,
      );
      final raw = response.data?['students'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AssignableStudentOption.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<TeacherLevelExamItem>> fetchLevelExams() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.levelExams);
      final data = response.data;
      final raw = data is List
          ? data
          : (data is Map<String, dynamic>
                ? data['exams'] ?? data['data']
                : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(TeacherLevelExamItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> openLevelExamForStudent({
    required String examId,
    required String studentId,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.openLevelExam(examId, studentId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Homework Catalog, Custom Assignment & Review ────────────────────────────

  Future<List<HomeworkTemplateItem>> fetchHomeworkCatalog({
    String? level,
    String? track,
    String? search,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.homeworkCatalog,
        queryParameters: {
          if (level != null && level.isNotEmpty && level != 'ALL')
            'level': level,
          if (track != null && track.isNotEmpty && track != 'ALL')
            'track': track,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final raw = response.data?['catalog'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(HomeworkTemplateItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<TeacherHomeworkItem>> fetchHomeworkList() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.homework,
      );
      final raw = response.data?['homework'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(TeacherHomeworkItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> assignHomeworkTemplate({
    required String templateId,
    required String studentId,
    String? dueDateIso,
    String? customNotes,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.homeworkAssignTemplate,
        data: {
          'templateId': templateId,
          'studentId': studentId,
          if (dueDateIso != null && dueDateIso.isNotEmpty)
            'dueDate': dueDateIso,
          if (customNotes != null && customNotes.trim().isNotEmpty)
            'customNotes': customNotes.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createCustomHomework({
    required String studentId,
    required String teacherId,
    required String title,
    String? description,
    String? attachmentUrl,
    String? dueDateIso,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.homework,
        data: {
          'studentId': studentId,
          'teacherId': teacherId,
          'title': title.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          if (attachmentUrl != null && attachmentUrl.trim().isNotEmpty)
            'attachmentUrl': attachmentUrl.trim(),
          if (dueDateIso != null && dueDateIso.isNotEmpty)
            'dueDate': dueDateIso,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> reviewHomework({
    required String homeworkId,
    required String teacherFeedback,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.homeworkReview(homeworkId),
        data: {'teacherFeedback': teacherFeedback.trim()},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Recorded Sessions / Videos ──────────────────────────────────────────────

  Future<List<TeacherRecordedSessionItem>> fetchRecordedSessions() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.recordedSessions,
      );
      final raw = response.data?['sessions'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(TeacherRecordedSessionItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createRecordedSession({
    required String title,
    required String category,
    required String videoUrl,
    String? titleHe,
    String? description,
    String? studentId,
    int sessionNumber = 1,
    int durationMinutes = 25,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.recordedSessions,
        data: {
          'title': title.trim(),
          'category': category.trim(),
          'videoUrl': videoUrl.trim(),
          'sessionNumber': sessionNumber,
          'durationMinutes': durationMinutes,
          if (titleHe != null && titleHe.trim().isNotEmpty)
            'titleHe': titleHe.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          if (studentId != null && studentId.isNotEmpty) 'studentId': studentId,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteRecordedSession(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.recordedSessionById(id),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Practice Games CRUD & Unlock ────────────────────────────────────────────

  Future<List<TeacherGameItem>> fetchGames() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.games);
      final raw = response.data?['games'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(TeacherGameItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createGame(Map<String, dynamic> payload) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.games, data: payload);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateGame(String id, Map<String, dynamic> payload) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.gameById(id),
        data: payload,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteGame(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.gameById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> unlockGameForStudent({
    required String gameId,
    required String studentId,
    String? lessonId,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.gameUnlock(gameId),
        data: {
          'studentId': studentId,
          if (lessonId != null && lessonId.isNotEmpty) 'lessonId': lessonId,
        },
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
    ref.cacheFor(const Duration(minutes: 2));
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
      ref.cacheFor(const Duration(minutes: 2));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref
          .read(teacherWorkspaceRepositoryProvider)
          .fetchStudents(auth.user.teacherProfileId ?? auth.user.id);
    });

final teacherAssignableStudentsProvider =
    FutureProvider.autoDispose<List<AssignableStudentOption>>((ref) async {
      ref.cacheFor(const Duration(minutes: 2));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref
          .read(teacherWorkspaceRepositoryProvider)
          .fetchAssignableStudents();
    });

final teacherHomeworkCatalogProvider =
    FutureProvider.autoDispose<List<HomeworkTemplateItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 3));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref
          .read(teacherWorkspaceRepositoryProvider)
          .fetchHomeworkCatalog();
    });

final teacherHomeworkListProvider =
    FutureProvider.autoDispose<List<TeacherHomeworkItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 2));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref.read(teacherWorkspaceRepositoryProvider).fetchHomeworkList();
    });

final teacherRecordedSessionsProvider =
    FutureProvider.autoDispose<List<TeacherRecordedSessionItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 3));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref
          .read(teacherWorkspaceRepositoryProvider)
          .fetchRecordedSessions();
    });

final teacherGamesProvider = FutureProvider.autoDispose<List<TeacherGameItem>>((
  ref,
) async {
  ref.cacheFor(const Duration(minutes: 3));
  final auth = ref.watch(authControllerProvider);
  if (auth is! AuthAuthenticated) return const [];
  return ref.read(teacherWorkspaceRepositoryProvider).fetchGames();
});

final teacherLevelExamsProvider =
    FutureProvider.autoDispose<List<TeacherLevelExamItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 5));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref.read(teacherWorkspaceRepositoryProvider).fetchLevelExams();
    });

final teacherLessonDetailProvider = FutureProvider.autoDispose
    .family<TeacherLessonItem?, String>((ref, lessonId) async {
      ref.cacheFor(const Duration(minutes: 2));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return null;
      return ref
          .read(teacherWorkspaceRepositoryProvider)
          .fetchLessonById(lessonId);
    });
