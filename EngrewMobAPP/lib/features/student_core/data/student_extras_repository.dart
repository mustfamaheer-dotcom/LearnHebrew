import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/cache_for_extension.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../practice/domain/entities/practice_models.dart';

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

final class StudentProgressData {
  const StudentProgressData({
    required this.totalLessonsCompleted,
    required this.attendanceRate,
    required this.homeworkCompletionRate,
    required this.currentStreakDays,
    required this.totalXp,
    required this.levelCode,
    required this.masteryPercent,
    required this.gamesPlayed,
    required this.averageScore,
  });

  final int totalLessonsCompleted;
  final double attendanceRate;
  final double homeworkCompletionRate;
  final int currentStreakDays;
  final int totalXp;
  final String levelCode;
  final double masteryPercent;
  final int gamesPlayed;
  final double averageScore;

  factory StudentProgressData.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : json;
    final attendance = json['attendance'] is Map<String, dynamic>
        ? json['attendance'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final homework = json['homework'] is Map<String, dynamic>
        ? json['homework'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final games = json['games'] is Map<String, dynamic>
        ? json['games'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return StudentProgressData(
      totalLessonsCompleted:
          (summary['completedLessons'] ??
                  summary['totalLessonsCompleted'] ??
                  attendance['completed'] ??
                  0)
              is num
          ? ((summary['completedLessons'] ??
                        summary['totalLessonsCompleted'] ??
                        attendance['completed'] ??
                        0)
                    as num)
                .toInt()
          : 0,
      attendanceRate:
          ((attendance['rate'] ?? summary['attendanceRate'] ?? 0) as num)
              .toDouble(),
      homeworkCompletionRate:
          ((homework['completionRate'] ??
                      summary['homeworkCompletionRate'] ??
                      0)
                  as num)
              .toDouble(),
      currentStreakDays:
          ((summary['streakDays'] ?? summary['currentStreak'] ?? 0) as num)
              .toInt(),
      totalXp: ((summary['totalPoints'] ?? summary['totalXp'] ?? 0) as num)
          .toInt(),
      levelCode: (summary['levelCode'] ?? summary['level'] ?? 'A1').toString(),
      masteryPercent:
          ((summary['masteryPercent'] ?? summary['levelProgress'] ?? 0) as num)
              .toDouble(),
      gamesPlayed:
          ((games['totalPlayed'] ?? summary['gamesPlayed'] ?? 0) as num)
              .toInt(),
      averageScore:
          ((games['averageScore'] ?? summary['averageGameScore'] ?? 0) as num)
              .toDouble(),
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
    required this.currency,
    required this.lessonsCount,
    required this.validityDays,
  });

  final String id;
  final String name;
  final String? nameHe;
  final String? description;
  final double price;
  final String currency;
  final int lessonsCount;
  final int validityDays;

  factory PackageCatalogItem.fromJson(Map<String, dynamic> json) {
    return PackageCatalogItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Lesson Package').toString(),
      nameHe: json['nameHe']?.toString(),
      description: json['description']?.toString(),
      price: ((json['price'] ?? 0) as num).toDouble(),
      currency: (json['currency'] ?? 'USD').toString(),
      lessonsCount: ((json['lessonsCount'] ?? json['lessonsTotal'] ?? 0) as num)
          .toInt(),
      validityDays: ((json['validityDays'] ?? 30) as num).toInt(),
    );
  }
}

final class LevelExamAttemptItem {
  const LevelExamAttemptItem({
    required this.id,
    required this.examId,
    required this.title,
    required this.levelCode,
    required this.status,
    required this.questions,
    this.score,
    this.passed,
  });

  final String id;
  final String examId;
  final String title;
  final String levelCode;
  final String status;
  final int? score;
  final bool? passed;
  final List<Map<String, dynamic>> questions;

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
      levelCode: (level['code'] ?? exam['levelCode'] ?? 'A1').toString(),
      status: (json['status'] ?? 'OPEN').toString(),
      score: (json['score'] as num?)?.toInt(),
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
    required this.name,
    this.nameHe,
    required this.type,
    required this.rarity,
    required this.isEquipped,
    this.badgeIcon,
  });

  final String storeItemId;
  final String name;
  final String? nameHe;
  final String type;
  final String rarity;
  final bool isEquipped;
  final String? badgeIcon;

  factory InventoryCosmeticItem.fromJson(Map<String, dynamic> json) {
    final item = json['storeItem'] is Map<String, dynamic>
        ? json['storeItem'] as Map<String, dynamic>
        : json;
    return InventoryCosmeticItem(
      storeItemId: (json['storeItemId'] ?? item['id'] ?? '').toString(),
      name: (item['name'] ?? 'Item').toString(),
      nameHe: item['nameHe']?.toString(),
      type: (item['type'] ?? 'BADGE').toString(),
      rarity: (item['rarity'] ?? 'COMMON').toString(),
      isEquipped: json['isEquipped'] == true || json['equipped'] == true,
      badgeIcon: item['badgeIcon']?.toString(),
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
      discountPercent:
          ((json['discountPercent'] ?? json['percentOff'] ?? 0) as num)
              .toDouble(),
      discountAmount: ((json['discountAmount'] ?? 0) as num).toDouble(),
      finalAmount: ((json['finalAmount'] ?? 0) as num).toDouble(),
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

  Future<void> submitPackagePaymentRequest({
    required String packageId,
    required double amount,
    required String currency,
    String? notes,
  }) async {
    try {
      final form = FormData.fromMap({
        'packageId': packageId,
        'amount': amount.toString(),
        'currency': currency,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });
      await _dio.post<Map<String, dynamic>>(
        '/payments/my-submission',
        data: form,
      );
    } on DioException catch (e) {
      throw ApiErrorParser.fromDioException(e);
    }
  }

  Future<void> bookRegularLessons({
    required String studentId,
    required String teacherId,
    required int durationMinutes,
    required List<Map<String, dynamic>> recurringSlots,
    int weeksCount = 4,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lessonsRegular,
        data: {
          'studentId': studentId,
          'teacherId': teacherId,
          'durationMinutes': durationMinutes,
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

  Future<List<PracticeShortItem>> fetchShortsFiltered({String? track}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.shorts,
        queryParameters: (track != null && track != 'ALL')
            ? {'track': track}
            : null,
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
        attendanceRate: 0,
        homeworkCompletionRate: 0,
        currentStreakDays: 0,
        totalXp: 0,
        levelCode: 'A1',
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
