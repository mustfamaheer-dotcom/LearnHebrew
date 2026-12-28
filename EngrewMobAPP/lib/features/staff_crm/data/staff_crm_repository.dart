import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/cache_for_extension.dart';
import '../../../core/providers/core_providers.dart';
import 'staff_crm_models.dart';

export 'staff_crm_models.dart';

class StaffCrmRepository {
  const StaffCrmRepository(this._dio);

  final Dio _dio;

  // ── Free Trials ─────────────────────────────────────────────────────────────

  Future<FreeTrialsResponse> fetchFreeTrials({
    String? search,
    String? status,
    String? targetLanguage,
    String? teacherId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.freeTrials,
        queryParameters: {
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (status != null && status != 'ALL') 'status': status,
          if (targetLanguage != null && targetLanguage != 'ALL')
            'targetLanguage': targetLanguage,
          if (teacherId != null && teacherId != 'ALL') 'teacherId': teacherId,
        },
      );
      final data = response.data ?? const <String, dynamic>{};
      final raw = data['trials'];
      final trials = raw is List
          ? raw
                .whereType<Map<String, dynamic>>()
                .map(FreeTrialItem.fromJson)
                .toList(growable: false)
          : const <FreeTrialItem>[];
      final stats = FreeTrialStats.fromJson(
        data['stats'] is Map<String, dynamic>
            ? data['stats'] as Map<String, dynamic>
            : null,
      );
      return FreeTrialsResponse(trials: trials, stats: stats);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createFreeTrial({
    String? studentId,
    required String studentName,
    String? studentEmail,
    required String studentPhone,
    String nativeLanguage = 'ar',
    String targetLanguage = 'en',
    String? levelEstimate,
    String? teacherId,
    required DateTime scheduledAt,
    int durationMinutes = 25,
    String? meetingLink,
    String source = 'SALES',
    String? notes,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.freeTrials,
        data: {
          if (studentId != null && studentId.isNotEmpty) 'studentId': studentId,
          'studentName': studentName.trim(),
          if (studentEmail != null && studentEmail.trim().isNotEmpty)
            'studentEmail': studentEmail.trim(),
          'studentPhone': studentPhone.trim(),
          'nativeLanguage': nativeLanguage,
          'targetLanguage': targetLanguage,
          if (levelEstimate != null && levelEstimate.isNotEmpty)
            'levelEstimate': levelEstimate,
          if (teacherId != null && teacherId.isNotEmpty) 'teacherId': teacherId,
          'scheduledAt': scheduledAt.toUtc().toIso8601String(),
          'durationMinutes': durationMinutes,
          if (meetingLink != null && meetingLink.trim().isNotEmpty)
            'meetingLink': meetingLink.trim(),
          'source': source,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateFreeTrial(
    String id, {
    required String studentName,
    String? studentEmail,
    required String studentPhone,
    String? nativeLanguage,
    String? targetLanguage,
    String? levelEstimate,
    String? teacherId,
    required DateTime scheduledAt,
    int durationMinutes = 25,
    String? meetingLink,
    String? source,
    String? notes,
    String? status,
    String? teacherFeedback,
  }) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.freeTrialById(id),
        data: {
          'studentName': studentName.trim(),
          'studentEmail': studentEmail?.trim().isNotEmpty == true
              ? studentEmail!.trim()
              : null,
          'studentPhone': studentPhone.trim(),
          'nativeLanguage': ?nativeLanguage,
          'targetLanguage': ?targetLanguage,
          'levelEstimate': levelEstimate,
          'teacherId': teacherId?.isNotEmpty == true ? teacherId : null,
          'scheduledAt': scheduledAt.toUtc().toIso8601String(),
          'durationMinutes': durationMinutes,
          'meetingLink': meetingLink?.trim().isNotEmpty == true
              ? meetingLink!.trim()
              : null,
          'source': ?source,
          'notes': notes?.trim().isNotEmpty == true ? notes!.trim() : null,
          'status': ?status,
          'teacherFeedback': teacherFeedback?.trim().isNotEmpty == true
              ? teacherFeedback!.trim()
              : null,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateFreeTrialStatus(
    String id, {
    required String status,
    String? teacherFeedback,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.freeTrialStatus(id),
        data: {
          'status': status,
          if (teacherFeedback != null && teacherFeedback.trim().isNotEmpty)
            'teacherFeedback': teacherFeedback.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<bool> convertTrial(String id) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.freeTrialConvert(id),
      );
      return response.data?['alreadyExisted'] == true;
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteFreeTrial(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.freeTrialById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Students Directory & Family ─────────────────────────────────────────────

  Future<List<CrmStudentItem>> fetchStudents({String? search}) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.users,
        queryParameters: {
          'role': 'STUDENT',
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic>
                ? (body['users'] ?? body['data'])
                : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmStudentItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createStudent({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? phone,
    String? nativeLanguageId,
    String? learningLanguageId,
    String? levelId,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.users,
        data: {
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim(),
          'password': password,
          'role': 'STUDENT',
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (nativeLanguageId != null && nativeLanguageId.isNotEmpty)
            'nativeLanguageId': nativeLanguageId,
          if (learningLanguageId != null && learningLanguageId.isNotEmpty)
            'learningLanguageId': learningLanguageId,
          if (levelId != null && levelId.isNotEmpty) 'levelId': levelId,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateStudentProfile(
    String userId, {
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
    String? nativeLanguageId,
    String? notes,
  }) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.userProfile(userId),
        data: {
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim(),
          'phone': phone?.trim().isNotEmpty == true ? phone!.trim() : null,
          'nativeLanguageId': ?nativeLanguageId,
          if (notes != null) 'notes': notes.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<CrmFamilyInfo> fetchFamily(String userId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.userFamily(userId),
      );
      return CrmFamilyInfo.fromJson(response.data ?? const <String, dynamic>{});
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createChildAccount(
    String parentUserId, {
    required String firstName,
    required String lastName,
    String? email,
    String? password,
    String familyRole = 'CHILD',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userChildren(parentUserId),
        data: {
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          if (password != null && password.length >= 6) 'password': password,
          'familyRole': familyRole,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> unlinkFamilyMember(String childUserId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.userUnlinkFamily(childUserId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> addBonusLesson(
    String userId, {
    required String sessionTypeId,
    int quantity = 1,
    String? reason,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userBonusLesson(userId),
        data: {
          'sessionTypeId': sessionTypeId,
          'quantity': quantity,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Payments & Packages ─────────────────────────────────────────────────────

  Future<List<CrmPaymentItem>> fetchPayments({String? status}) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.payments,
        queryParameters: {
          if (status != null && status != 'ALL') 'status': status,
        },
      );
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic>
                ? (body['payments'] ?? body['data'])
                : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmPaymentItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  /// Submits a payment proof screenshot on behalf of a student via
  /// `POST /api/v1/payments` (`multipart/form-data`, field `screenshot`).
  Future<void> submitPaymentWithScreenshot({
    required String studentId,
    required String packageId,
    required Uint8List screenshotBytes,
    required String filename,
    String? notes,
  }) async {
    try {
      final formData = FormData.fromMap({
        'studentId': studentId,
        'packageId': packageId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'screenshot': MultipartFile.fromBytes(
          screenshotBytes,
          filename: filename,
          contentType: DioMediaType.parse(
            filename.toLowerCase().endsWith('.jpg') ||
                    filename.toLowerCase().endsWith('.jpeg')
                ? 'image/jpeg'
                : filename.toLowerCase().endsWith('.webp')
                ? 'image/webp'
                : 'image/png',
          ),
        ),
      });
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.payments,
        data: formData,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<CrmPackageItem>> fetchPackages() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.packages);
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic>
                ? (body['packages'] ?? body['data'])
                : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmPackageItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> assignPackage({
    required String packageId,
    required String studentId,
    int? customCredits,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.assignPackage(packageId),
        data: {
          'studentId': studentId,
          if (customCredits != null && customCredits > 0)
            'customCredits': customCredits,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Lessons, Teachers & Surveys (CS Support) ───────────────────────────────

  Future<List<CrmLessonItem>> fetchLessons() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.lessons);
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic>
                ? (body['lessons'] ?? body['data'])
                : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmLessonItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<CrmTeacherItem>> fetchTeachers() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.teachers);
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic>
                ? (body['teachers'] ?? body['data'])
                : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmTeacherItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<CrmTeacherSlot>> fetchTeacherSlots(String teacherId) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.teacherSlots(teacherId),
      );
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic> ? body['slots'] : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmTeacherSlot.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> bookLessonForStudent({
    required String studentId,
    required String teacherId,
    required DateTime scheduledAt,
    required int durationMinutes,
    String? timeSlotId,
    String? zoomLink,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.lessons,
        data: {
          'studentId': studentId,
          'teacherId': teacherId,
          'scheduledAt': scheduledAt.toUtc().toIso8601String(),
          'durationMinutes': durationMinutes,
          if (timeSlotId != null && timeSlotId.isNotEmpty)
            'timeSlotId': timeSlotId,
          if (zoomLink != null && zoomLink.trim().isNotEmpty)
            'zoomLink': zoomLink.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<CrmSurveyItem>> fetchSurveys() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.feedbackSurveys);
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic>
                ? (body['surveys'] ?? body['data'])
                : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmSurveyItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Reference Lookups (Languages, Levels, Session Types) ────────────────────

  Future<List<CrmLanguageOption>> fetchLanguages() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.languages);
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic> ? body['languages'] : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmLanguageOption.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<CrmLevelOption>> fetchLevels() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.levels);
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic> ? body['levels'] : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmLevelOption.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<CrmSessionTypeOption>> fetchSessionTypes() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.sessionTypes);
      final body = response.data;
      final raw = body is List
          ? body
          : (body is Map<String, dynamic> ? body['sessionTypes'] : null);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CrmSessionTypeOption.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

// ── Riverpod Providers (all autoDispose providers use ref.cacheFor) ───────────

final staffCrmRepositoryProvider = Provider<StaffCrmRepository>((ref) {
  return StaffCrmRepository(ref.watch(dioProvider));
});

final freeTrialsResponseProvider =
    FutureProvider.autoDispose<FreeTrialsResponse>((ref) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(staffCrmRepositoryProvider).fetchFreeTrials();
    });

final crmStudentsProvider = FutureProvider.autoDispose<List<CrmStudentItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(staffCrmRepositoryProvider).fetchStudents();
});

final crmPaymentsProvider = FutureProvider.autoDispose<List<CrmPaymentItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(staffCrmRepositoryProvider).fetchPayments();
});

final crmPackagesProvider = FutureProvider.autoDispose<List<CrmPackageItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 5));
  return ref.read(staffCrmRepositoryProvider).fetchPackages();
});

final crmTeachersProvider = FutureProvider.autoDispose<List<CrmTeacherItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 5));
  return ref.read(staffCrmRepositoryProvider).fetchTeachers();
});

final crmTeacherSlotsProvider = FutureProvider.autoDispose
    .family<List<CrmTeacherSlot>, String>((ref, teacherId) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(staffCrmRepositoryProvider).fetchTeacherSlots(teacherId);
    });

final crmLessonsProvider = FutureProvider.autoDispose<List<CrmLessonItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(staffCrmRepositoryProvider).fetchLessons();
});

final crmSurveysProvider = FutureProvider.autoDispose<List<CrmSurveyItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 5));
  return ref.read(staffCrmRepositoryProvider).fetchSurveys();
});

final crmLanguagesProvider =
    FutureProvider.autoDispose<List<CrmLanguageOption>>((ref) {
      ref.cacheFor(const Duration(minutes: 10));
      return ref.read(staffCrmRepositoryProvider).fetchLanguages();
    });

final crmLevelsProvider = FutureProvider.autoDispose<List<CrmLevelOption>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 10));
  return ref.read(staffCrmRepositoryProvider).fetchLevels();
});

final crmSessionTypesProvider =
    FutureProvider.autoDispose<List<CrmSessionTypeOption>>((ref) {
      ref.cacheFor(const Duration(minutes: 10));
      return ref.read(staffCrmRepositoryProvider).fetchSessionTypes();
    });

final crmStudentFamilyProvider = FutureProvider.autoDispose
    .family<CrmFamilyInfo, String>((ref, userId) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(staffCrmRepositoryProvider).fetchFamily(userId);
    });
