import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/cache_for_extension.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../practice/domain/entities/practice_models.dart';
import '../domain/entities/student_models.dart';

double _toDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _toInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

final class RecordedSessionItem {
  const RecordedSessionItem({
    required this.id,
    required this.title,
    required this.videoUrl,
    this.description,
    this.category,
    this.durationMinutes,
    this.teacherName,
    this.recordedAt,
  });

  final String id;
  final String title;
  final String videoUrl;
  final String? description;
  final String? category;
  final int? durationMinutes;
  final String? teacherName;
  final DateTime? recordedAt;

  factory RecordedSessionItem.fromJson(Map<String, dynamic> json) {
    final teacher = json['teacher'] is Map<String, dynamic>
        ? json['teacher'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final tUser = teacher['user'] is Map<String, dynamic>
        ? teacher['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final tName = '${tUser['firstName'] ?? ''} ${tUser['lastName'] ?? ''}'
        .trim();
    return RecordedSessionItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Recorded Lesson').toString(),
      videoUrl: (json['videoUrl'] ?? json['recordingUrl'] ?? '').toString(),
      description: json['description']?.toString(),
      category: json['category']?.toString(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt(),
      teacherName: tName.isEmpty ? json['teacherName']?.toString() : tName,
      recordedAt: DateTime.tryParse(
        (json['recordedAt'] ?? json['createdAt'] ?? '').toString(),
      ),
    );
  }
}

final class StudentCertificateItem {
  const StudentCertificateItem({
    required this.id,
    required this.title,
    required this.levelCode,
    required this.issuedAt,
    this.certificateNumber,
    this.languageCode,
  });

  final String id;
  final String title;
  final String levelCode;
  final DateTime issuedAt;
  final String? certificateNumber;
  final String? languageCode;

  factory StudentCertificateItem.fromJson(Map<String, dynamic> json) {
    return StudentCertificateItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['levelName'] ?? 'Certificate of Completion')
          .toString(),
      levelCode: (json['levelCode'] ?? json['level'] ?? 'A1').toString(),
      certificateNumber: json['certificateNumber']?.toString(),
      languageCode: json['languageCode']?.toString(),
      issuedAt:
          DateTime.tryParse(
            (json['issuedAt'] ?? json['createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
    );
  }
}

final class WeeklyAttendancePoint {
  const WeeklyAttendancePoint({
    required this.weekLabel,
    required this.completedLessons,
    required this.scheduledLessons,
    required this.attendanceRate,
    required this.points,
  });

  final String weekLabel;
  final int completedLessons;
  final int scheduledLessons;
  final double attendanceRate;
  final int points;

  factory WeeklyAttendancePoint.fromJson(Map<String, dynamic> json) {
    return WeeklyAttendancePoint(
      weekLabel: (json['weekLabel'] ?? '').toString(),
      completedLessons: _toInt(json['completedLessons']),
      scheduledLessons: _toInt(json['scheduledLessons']),
      attendanceRate: _toDouble(json['attendanceRate']),
      points: _toInt(json['points']),
    );
  }
}

final class GameAccuracyStat {
  const GameAccuracyStat({
    required this.type,
    required this.gamesPlayed,
    required this.avgScore,
    required this.accuracyRate,
  });

  final String type;
  final int gamesPlayed;
  final double avgScore;
  final double accuracyRate;

  factory GameAccuracyStat.fromJson(Map<String, dynamic> json) {
    return GameAccuracyStat(
      type: (json['type'] ?? 'PRACTICE').toString(),
      gamesPlayed: _toInt(json['gamesPlayed']),
      avgScore: _toDouble(json['avgScore']),
      accuracyRate: _toDouble(json['accuracyRate']),
    );
  }
}

final class LevelMilestoneItem {
  const LevelMilestoneItem({
    required this.level,
    required this.label,
    required this.labelHe,
    required this.targetPoints,
    required this.isCompleted,
    required this.isCurrent,
  });

  final String level;
  final String label;
  final String labelHe;
  final int targetPoints;
  final bool isCompleted;
  final bool isCurrent;

  String localizedLabel(String languageCode) =>
      languageCode == 'he' && labelHe.isNotEmpty ? labelHe : label;

  factory LevelMilestoneItem.fromJson(Map<String, dynamic> json) {
    return LevelMilestoneItem(
      level: (json['level'] ?? '').toString(),
      label: (json['label'] ?? json['level'] ?? '').toString(),
      labelHe: (json['labelHe'] ?? json['label'] ?? '').toString(),
      targetPoints: _toInt(json['targetPoints']),
      isCompleted: json['isCompleted'] == true,
      isCurrent: json['isCurrent'] == true,
    );
  }
}

final class StudentProgressData {
  const StudentProgressData({
    required this.totalLessonsCompleted,
    required this.totalLessons,
    required this.totalStudyHours,
    required this.attendanceRate,
    required this.completedHomework,
    required this.currentStreakDays,
    required this.totalXp,
    required this.levelCode,
    required this.currentLevelLabel,
    required this.currentLevelLabelHe,
    required this.nextLevelLabel,
    required this.pointsToNextLevel,
    required this.masteryPercent,
    required this.gamesPlayed,
    required this.averageScore,
    this.learningLanguageCode = 'he',
    this.weeklyAttendance = const [],
    this.gameAccuracy = const [],
    this.milestones = const [],
  });

  final int totalLessonsCompleted;
  final int totalLessons;
  final String totalStudyHours;
  final double attendanceRate;
  final int completedHomework;
  final int currentStreakDays;
  final int totalXp;
  final String levelCode;
  final String currentLevelLabel;
  final String currentLevelLabelHe;
  final String nextLevelLabel;
  final int pointsToNextLevel;
  final double masteryPercent;
  final int gamesPlayed;
  final double averageScore;
  final String learningLanguageCode;
  final List<WeeklyAttendancePoint> weeklyAttendance;
  final List<GameAccuracyStat> gameAccuracy;
  final List<LevelMilestoneItem> milestones;

  String localizedLevelLabel(String languageCode) =>
      languageCode == 'he' && currentLevelLabelHe.isNotEmpty
      ? currentLevelLabelHe
      : currentLevelLabel;

  factory StudentProgressData.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : json;
    final progression = json['progression'] is Map<String, dynamic>
        ? json['progression'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rawWeekly = json['weeklyAttendance'];
    final weekly = rawWeekly is List
        ? rawWeekly
              .whereType<Map<String, dynamic>>()
              .map(WeeklyAttendancePoint.fromJson)
              .toList(growable: false)
        : const <WeeklyAttendancePoint>[];

    final rawGames = json['gameAccuracy'];
    final games = rawGames is List
        ? rawGames
              .whereType<Map<String, dynamic>>()
              .map(GameAccuracyStat.fromJson)
              .toList(growable: false)
        : const <GameAccuracyStat>[];

    final rawMilestones = progression['milestones'];
    final milestones = rawMilestones is List
        ? rawMilestones
              .whereType<Map<String, dynamic>>()
              .map(LevelMilestoneItem.fromJson)
              .toList(growable: false)
        : const <LevelMilestoneItem>[];

    final avgAccuracy = games.isEmpty
        ? 0.0
        : games.fold<double>(0, (sum, g) => sum + g.accuracyRate) /
              games.length;

    final lvl =
        (progression['currentLevel'] ??
                student['level'] ??
                summary['levelCode'] ??
                'A1')
            .toString();

    return StudentProgressData(
      totalLessonsCompleted: _toInt(
        summary['completedLessons'] ?? summary['totalLessonsCompleted'],
      ),
      totalLessons: _toInt(summary['totalLessons']),
      totalStudyHours: (summary['totalStudyHours'] ?? '0.0').toString(),
      attendanceRate: _toDouble(
        summary['overallAttendanceRate'] ?? summary['attendanceRate'],
      ),
      completedHomework: _toInt(summary['completedHomework']),
      currentStreakDays: _toInt(student['streakDays'] ?? summary['streakDays']),
      totalXp: _toInt(student['totalPoints'] ?? summary['totalPoints']),
      levelCode: lvl,
      currentLevelLabel: (progression['currentLevelLabel'] ?? lvl).toString(),
      currentLevelLabelHe:
          (progression['currentLevelLabelHe'] ??
                  progression['currentLevelLabel'] ??
                  lvl)
              .toString(),
      nextLevelLabel: (progression['nextLevelLabel'] ?? '').toString(),
      pointsToNextLevel: _toInt(progression['pointsToNextLevel']),
      masteryPercent: _toDouble(
        progression['progressPercentage'] ?? summary['masteryPercent'],
      ),
      gamesPlayed: _toInt(
        summary['totalGamesPlayed'] ?? summary['gamesPlayed'],
      ),
      averageScore: avgAccuracy,
      learningLanguageCode: (progression['learningLanguageCode'] ?? 'he')
          .toString(),
      weeklyAttendance: weekly,
      gameAccuracy: games,
      milestones: milestones,
    );
  }
}

final class PackageCatalogItem {
  const PackageCatalogItem({
    required this.id,
    required this.name,
    this.nameHe,
    this.description,
    required this.price,
    this.originalPrice,
    this.onSale = false,
    this.isPopular = false,
    required this.currency,
    required this.lessonsCount,
    required this.validityDays,
  });

  final String id;
  final String name;
  final String? nameHe;
  final String? description;
  final double price;
  final double? originalPrice;
  final bool onSale;
  final bool isPopular;
  final String currency;
  final int lessonsCount;
  final int validityDays;

  String localizedName(String languageCode) =>
      languageCode == 'he' && (nameHe ?? '').isNotEmpty ? nameHe! : name;

  factory PackageCatalogItem.fromJson(Map<String, dynamic> json) {
    return PackageCatalogItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Lesson Package').toString(),
      nameHe: json['nameHe']?.toString(),
      description: json['description']?.toString(),
      price: _toDouble(json['price'] ?? json['priceIls']),
      originalPrice: json['originalPrice'] != null
          ? _toDouble(json['originalPrice'])
          : null,
      onSale: json['onSale'] == true,
      isPopular: json['isPopular'] == true,
      currency: (json['currency'] ?? 'USD').toString(),
      lessonsCount: _toInt(
        json['totalLessons'] ?? json['lessonsCount'] ?? json['lessonsTotal'],
      ),
      validityDays: _toInt(json['validityDays'], 30),
    );
  }
}

final class LevelExamAttemptItem {
  const LevelExamAttemptItem({
    required this.id,
    required this.examId,
    required this.title,
    this.titleHe,
    required this.levelCode,
    this.levelLabelEn,
    this.levelLabelHe,
    required this.status,
    required this.questions,
    this.passingScore = 70,
    this.score,
    this.passed,
  });

  final String id;
  final String examId;
  final String title;
  final String? titleHe;
  final String levelCode;
  final String? levelLabelEn;
  final String? levelLabelHe;
  final String status;
  final int passingScore;
  final int? score;
  final bool? passed;
  final List<Map<String, dynamic>> questions;

  bool get canAttempt =>
      status == 'PENDING' || status == 'OPEN' || status == 'IN_PROGRESS';

  String localizedTitle(String languageCode) =>
      languageCode == 'he' && (titleHe ?? '').isNotEmpty ? titleHe! : title;

  factory LevelExamAttemptItem.fromJson(Map<String, dynamic> json) {
    final exam = json['exam'] is Map<String, dynamic>
        ? json['exam'] as Map<String, dynamic>
        : json;
    final level = exam['level'] is Map<String, dynamic>
        ? exam['level'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawQuestions = exam['questions'];
    return LevelExamAttemptItem(
      id: (json['id'] ?? '').toString(),
      examId: (json['examId'] ?? exam['id'] ?? '').toString(),
      title: (exam['title'] ?? 'Level Exam').toString(),
      titleHe: exam['titleHe']?.toString(),
      levelCode: (level['code'] ?? exam['levelCode'] ?? 'A1').toString(),
      levelLabelEn: level['labelEn']?.toString(),
      levelLabelHe: level['labelHe']?.toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      passingScore: _toInt(exam['passingScore'], 70),
      score: json['score'] != null ? _toInt(json['score']) : null,
      passed: json['passed'] as bool?,
      questions: rawQuestions is List
          ? rawQuestions.whereType<Map<String, dynamic>>().toList(
              growable: false,
            )
          : const [],
    );
  }
}

final class InventoryCosmeticItem {
  const InventoryCosmeticItem({
    required this.storeItemId,
    required this.nameEn,
    this.nameHe,
    this.nameAr,
    required this.type,
    required this.rarity,
    required this.isEquipped,
    this.badgeIcon,
    this.borderColor,
    this.glowColor,
    this.nicknameColor,
  });

  final String storeItemId;
  final String nameEn;
  final String? nameHe;
  final String? nameAr;
  final String type;
  final String rarity;
  final bool isEquipped;
  final String? badgeIcon;
  final String? borderColor;
  final String? glowColor;
  final String? nicknameColor;

  String localizedName(String languageCode) {
    if (languageCode == 'he' && (nameHe ?? '').isNotEmpty) return nameHe!;
    if (languageCode == 'ar' && (nameAr ?? '').isNotEmpty) return nameAr!;
    return nameEn;
  }

  factory InventoryCosmeticItem.fromJson(Map<String, dynamic> json) {
    final item = json['storeItem'] is Map<String, dynamic>
        ? json['storeItem'] as Map<String, dynamic>
        : json;
    return InventoryCosmeticItem(
      storeItemId: (json['storeItemId'] ?? item['id'] ?? '').toString(),
      nameEn: (item['nameEn'] ?? item['name'] ?? 'Item').toString(),
      nameHe: item['nameHe']?.toString(),
      nameAr: item['nameAr']?.toString(),
      type: (item['type'] ?? 'AVATAR_FRAME').toString(),
      rarity: (item['rarity'] ?? 'COMMON').toString(),
      isEquipped: json['isEquipped'] == true || json['equipped'] == true,
      badgeIcon: (item['nicknameBadgeIcon'] ?? item['badgeIcon'])?.toString(),
      borderColor: item['frameBorderColor']?.toString(),
      glowColor: item['frameGlowColor']?.toString(),
      nicknameColor: (item['nicknameTextColor'] ?? item['nicknameColor'])
          ?.toString(),
    );
  }
}

final class CouponValidationResult {
  const CouponValidationResult({
    required this.code,
    required this.discountPercent,
    required this.discountAmount,
    required this.finalAmount,
  });

  final String code;
  final double discountPercent;
  final double discountAmount;
  final double finalAmount;

  factory CouponValidationResult.fromJson(Map<String, dynamic> json) {
    return CouponValidationResult(
      code: (json['code'] ?? '').toString(),
      discountPercent: _toDouble(
        json['discountPercent'] ?? json['percentOff'] ?? json['discountValue'],
      ),
      discountAmount: _toDouble(json['discountAmount']),
      finalAmount: _toDouble(json['finalAmount']),
    );
  }
}

class StudentExtrasRepository {
  const StudentExtrasRepository(this._dio);

  final Dio _dio;

  Future<List<RecordedSessionItem>> fetchRecordedSessions() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.recordedSessions,
      );
      final raw = res.data?['sessions'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(RecordedSessionItem.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<StudentProgressData> fetchProgress(String studentId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.studentProgress(studentId),
      );
      return StudentProgressData.fromJson(res.data ?? const {});
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<StudentCertificateItem>> fetchCertificates(
    String studentId,
  ) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.studentCertificates(studentId),
      );
      final raw = res.data?['certificates'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(StudentCertificateItem.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<PackageCatalogItem>> fetchPackages() async {
    try {
      final res = await _dio.get<dynamic>(ApiEndpoints.packages);
      final body = res.data;
      final list = body is List
          ? body
          : (body is Map<String, dynamic> && body['packages'] is List
                ? body['packages'] as List
                : const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(PackageCatalogItem.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> fetchSessionPricing() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.settingsSessionPricing,
      );
      final pricing = res.data?['pricing'];
      return pricing is Map<String, dynamic> ? pricing : const {};
    } on DioException {
      return const {};
    }
  }

  Future<CouponValidationResult> validateCoupon({
    required String code,
    double amount = 100,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.validateCoupon,
        data: {'code': code.trim(), 'amount': amount},
      );
      return CouponValidationResult.fromJson(res.data ?? const {});
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<TeacherOpenSlot>> fetchTeacherSlots({
    required String teacherId,
    required String teacherName,
    String? teacherAvatarUrl,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.teacherSlots(teacherId),
      );
      final raw = res.data?['slots'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .where((s) => s['isAvailable'] != false)
          .map(
            (s) => TeacherOpenSlot(
              id: (s['id'] ?? '').toString(),
              teacherId: teacherId,
              teacherName: teacherName,
              teacherAvatarUrl: teacherAvatarUrl,
              startTime: (s['startTime'] ?? '09:00').toString(),
              dayOfWeek: _toInt(s['dayOfWeek']),
              date: s['date'] is String
                  ? DateTime.tryParse(s['date'] as String)
                  : null,
            ),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<void> bookRegularLessons({
    required String studentId,
    required String teacherId,
    required int durationMinutes,
    required List<Map<String, dynamic>> recurringSlots,
    String? sessionTypeId,
    int weeksCount = 4,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lessonsRegular,
        data: {
          'studentId': studentId,
          'teacherId': teacherId,
          'durationMinutes': durationMinutes,
          if (sessionTypeId != null && sessionTypeId.isNotEmpty)
            'sessionTypeId': sessionTypeId,
          'recurringSlots': recurringSlots,
          'weeksCount': weeksCount,
        },
      );
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<void> rescheduleLesson({
    required String lessonId,
    required String newTimeSlotId,
    required DateTime newScheduledAtUtc,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.rescheduleLesson(lessonId),
        data: {
          'newTimeSlotId': newTimeSlotId,
          'newScheduledAt': newScheduledAtUtc.toUtc().toIso8601String(),
        },
      );
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<void> submitLessonFeedback({
    required String lessonId,
    required int qualityRating,
    int difficulty = 3,
    int paceRating = 3,
    String? comments,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.feedbackLessonById(lessonId),
        data: {
          'qualityRating': qualityRating,
          'difficulty': difficulty,
          'paceRating': paceRating,
          if (comments != null && comments.isNotEmpty) 'comments': comments,
        },
      );
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<void> submitTeacherSurvey({
    required String teacherId,
    required int overallRating,
    int communication = 5,
    int knowledge = 5,
    int punctuality = 5,
    String? comments,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.feedbackSurveyByTeacher(teacherId),
        data: {
          'overallRating': overallRating,
          'communication': communication,
          'knowledge': knowledge,
          'punctuality': punctuality,
          if (comments != null && comments.isNotEmpty) 'comments': comments,
        },
      );
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<void> submitHomeworkNote({
    required String homeworkId,
    required String studentNote,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.homeworkSubmit(homeworkId),
        data: {'studentNote': studentNote},
      );
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<InventoryCosmeticItem>> fetchMyInventory() async {
    try {
      final res = await _dio.get<dynamic>(ApiEndpoints.myInventory);
      final body = res.data;
      final list = body is List
          ? body
          : (body is Map<String, dynamic> && body['items'] is List
                ? body['items'] as List
                : const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(InventoryCosmeticItem.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<void> equipItem({
    required String storeItemId,
    required bool equip,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.equipStoreItem,
        data: {'storeItemId': storeItemId, 'equip': equip},
      );
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<LevelExamAttemptItem>> fetchMyLevelExams() async {
    try {
      final res = await _dio.get<dynamic>(ApiEndpoints.myLevelExams);
      final body = res.data;
      final list = body is List
          ? body
          : (body is Map<String, dynamic> && body['exams'] is List
                ? body['exams'] as List
                : const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(LevelExamAttemptItem.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> submitLevelExam({
    required String attemptId,
    required Map<String, dynamic> answers,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.submitLevelExam(attemptId),
        data: {'answers': answers},
      );
      return res.data ?? const {};
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<PracticeShortItem>> fetchShortsFiltered({
    String? levelCode,
    String? languageTrack,
    String? tracks,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (levelCode != null && levelCode.isNotEmpty) {
        params['levelCode'] = levelCode;
      }
      if (languageTrack != null &&
          languageTrack.isNotEmpty &&
          languageTrack != 'ALL') {
        params['languageTrack'] = languageTrack;
      }
      if (tracks != null && tracks.isNotEmpty) {
        params['tracks'] = tracks;
      }
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.shorts,
        queryParameters: params.isEmpty ? null : params,
      );
      final raw = res.data?['shorts'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PracticeShortItem.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<GameItem>> fetchGamesFiltered({
    String? targetLanguage,
    String? level,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (targetLanguage != null && targetLanguage != 'ALL') {
        params['targetLanguage'] = targetLanguage;
      }
      if (level != null && level != 'ALL') {
        params['level'] = level;
      }
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.games,
        queryParameters: params.isEmpty ? null : params,
      );
      final raw = res.data?['games'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(GameItem.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<List<LeaderboardEntry>> fetchLeaderboardFiltered({
    required String period,
    String? level,
  }) async {
    try {
      final params = <String, dynamic>{'period': period};
      if (level != null && level != 'ALL') params['level'] = level;
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.leaderboard,
        queryParameters: params,
      );
      final raw = res.data?['leaderboard'];
      if (raw is! List) return const [];
      return [
        for (var i = 0; i < raw.length; i++)
          if (raw[i] is Map<String, dynamic>)
            LeaderboardEntry.fromJson(raw[i] as Map<String, dynamic>, i),
      ];
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }
}

final studentExtrasRepositoryProvider = Provider<StudentExtrasRepository>((
  ref,
) {
  return StudentExtrasRepository(ref.watch(dioProvider));
});

final recordedSessionsProvider =
    FutureProvider.autoDispose<List<RecordedSessionItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 5));
      return ref.watch(studentExtrasRepositoryProvider).fetchRecordedSessions();
    });

final studentProgressProvider = FutureProvider.autoDispose<StudentProgressData>(
  (ref) async {
    ref.cacheFor(const Duration(minutes: 2));
    final auth = ref.watch(authControllerProvider);
    if (auth is! AuthAuthenticated) {
      return const StudentProgressData(
        totalLessonsCompleted: 0,
        totalLessons: 0,
        totalStudyHours: '0.0',
        attendanceRate: 0,
        completedHomework: 0,
        currentStreakDays: 0,
        totalXp: 0,
        levelCode: 'A1',
        currentLevelLabel: 'A1',
        currentLevelLabelHe: 'A1',
        nextLevelLabel: '',
        pointsToNextLevel: 0,
        masteryPercent: 0,
        gamesPlayed: 0,
        averageScore: 0,
      );
    }
    return ref
        .watch(studentExtrasRepositoryProvider)
        .fetchProgress(auth.user.studentLookupId);
  },
);

final studentCertificatesProvider =
    FutureProvider.autoDispose<List<StudentCertificateItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 5));
      final auth = ref.watch(authControllerProvider);
      if (auth is! AuthAuthenticated) return const [];
      return ref
          .watch(studentExtrasRepositoryProvider)
          .fetchCertificates(auth.user.studentLookupId);
    });

final packagesCatalogProvider =
    FutureProvider.autoDispose<List<PackageCatalogItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 10));
      return ref.watch(studentExtrasRepositoryProvider).fetchPackages();
    });

final sessionPricingProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) async {
    ref.cacheFor(const Duration(minutes: 10));
    return ref.watch(studentExtrasRepositoryProvider).fetchSessionPricing();
  },
);

final myLevelExamsProvider =
    FutureProvider.autoDispose<List<LevelExamAttemptItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.watch(studentExtrasRepositoryProvider).fetchMyLevelExams();
    });

final myInventoryProvider =
    FutureProvider.autoDispose<List<InventoryCosmeticItem>>((ref) async {
      ref.cacheFor(const Duration(minutes: 3));
      return ref.watch(studentExtrasRepositoryProvider).fetchMyInventory();
    });

final filteredShortsProvider = FutureProvider.autoDispose
    .family<
      List<PracticeShortItem>,
      ({String? levelCode, String? languageTrack, String? tracks})
    >((ref, filter) async {
      ref.cacheFor(const Duration(minutes: 3));
      return ref
          .watch(studentExtrasRepositoryProvider)
          .fetchShortsFiltered(
            levelCode: filter.levelCode,
            languageTrack: filter.languageTrack,
            tracks: filter.tracks,
          );
    });

final teacherSlotsForRescheduleProvider = FutureProvider.autoDispose
    .family<
      List<TeacherOpenSlot>,
      ({String teacherId, String teacherName, String? avatarUrl})
    >((ref, args) async {
      ref.cacheFor(const Duration(minutes: 2));
      return ref
          .watch(studentExtrasRepositoryProvider)
          .fetchTeacherSlots(
            teacherId: args.teacherId,
            teacherName: args.teacherName,
            teacherAvatarUrl: args.avatarUrl,
          );
    });

final filteredGamesProvider = FutureProvider.autoDispose
    .family<List<GameItem>, ({String? targetLanguage, String? level})>((
      ref,
      filter,
    ) async {
      ref.cacheFor(const Duration(minutes: 5));
      return ref
          .watch(studentExtrasRepositoryProvider)
          .fetchGamesFiltered(
            targetLanguage: filter.targetLanguage,
            level: filter.level,
          );
    });

final filteredLeaderboardProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, ({String period, String? level})>((
      ref,
      filter,
    ) async {
      ref.cacheFor(const Duration(minutes: 2));
      return ref
          .watch(studentExtrasRepositoryProvider)
          .fetchLeaderboardFiltered(period: filter.period, level: filter.level);
    });
