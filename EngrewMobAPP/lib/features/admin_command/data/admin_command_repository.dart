import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/cache_for_extension.dart';
import '../../../core/providers/core_providers.dart';

final class PaymentReviewItem {
  const PaymentReviewItem({
    required this.id,
    required this.studentName,
    required this.packageName,
    required this.status,
    required this.screenshotUrl,
    required this.createdAt,
    this.amount,
    this.currency,
    this.notes,
  });

  final String id;
  final String studentName;
  final String packageName;
  final String status;
  final String screenshotUrl;
  final DateTime createdAt;
  final double? amount;
  final String? currency;
  final String? notes;

  factory PaymentReviewItem.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final u = student['user'] is Map<String, dynamic>
        ? student['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final pkg = json['package'] is Map<String, dynamic>
        ? json['package'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final name = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
    return PaymentReviewItem(
      id: (json['id'] ?? '').toString(),
      studentName: name.isEmpty ? 'Student' : name,
      packageName: (pkg['name'] ?? 'Custom Package').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      screenshotUrl: (json['screenshotUrl'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble(),
      currency: json['currency']?.toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      notes: json['notes']?.toString(),
    );
  }
}

final class AdminKpiOverview {
  const AdminKpiOverview({required this.rawKpis});

  final Map<String, dynamic> rawKpis;

  num _n(String key) {
    final v = rawKpis[key];
    if (v is num) return v;
    return num.tryParse('$v') ?? 0;
  }

  num get totalRevenue => _n('totalRevenue');
  num get revenueMtd => _n('revenueMTD');
  num get revenueGrowth => _n('revenueGrowth');
  int get totalLessons => _n('totalLessons').toInt();
  int get completedLessons => _n('completedLessons').toInt();
  int get scheduledLessons => _n('scheduledLessons').toInt();
  int get cancelledLessons => _n('cancelledLessons').toInt();
  int get activeStudents => _n('activeStudents').toInt();
  int get totalStudents => _n('totalStudents').toInt();
  int get totalTeachers => _n('totalTeachers').toInt();
  int get totalPackages => _n('totalPackages').toInt();
  double get avgSatisfaction => _n('avgSatisfaction').toDouble();
  int get totalVerifiedReviews => _n('totalVerifiedReviews').toInt();
  double get lessonUtilization => _n('lessonUtilization').toDouble();
  double get homeworkCompletionRate => _n('homeworkCompletionRate').toDouble();
  int get totalStudentSessions => _n('totalStudentSessions').toInt();

  List<MapEntry<String, String>> get entries {
    return rawKpis.entries
        .take(8)
        .map((e) => MapEntry(e.key, '${e.value}'))
        .toList(growable: false);
  }
}

final class AdminUserItem {
  const AdminUserItem({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    required this.isActive,
    this.phone,
    this.avatarUrl,
    this.studentId,
    this.teacherId,
    this.levelId,
    this.levelCode,
    this.notes,
    this.parentId,
    this.isParent = false,
    this.familyRole,
    this.totalPoints = 0,
    this.coins = 0,
    this.createdAt,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String role;
  final bool isActive;
  final String? phone;
  final String? avatarUrl;
  final String? studentId;
  final String? teacherId;
  final String? levelId;
  final String? levelCode;
  final String? notes;
  final String? parentId;
  final bool isParent;
  final String? familyRole;
  final int totalPoints;
  final int coins;
  final DateTime? createdAt;

  String get fullName => '$firstName $lastName'.trim();

  factory AdminUserItem.fromJson(Map<String, dynamic> json) {
    final sp = json['studentProfile'] is Map<String, dynamic>
        ? json['studentProfile'] as Map<String, dynamic>
        : (json['student'] is Map<String, dynamic>
              ? json['student'] as Map<String, dynamic>
              : null);
    final tp = json['teacherProfile'] is Map<String, dynamic>
        ? json['teacherProfile'] as Map<String, dynamic>
        : (json['teacher'] is Map<String, dynamic>
              ? json['teacher'] as Map<String, dynamic>
              : null);
    final levelModel = sp?['levelModel'] is Map<String, dynamic>
        ? sp!['levelModel'] as Map<String, dynamic>
        : null;
    return AdminUserItem(
      id: (json['id'] ?? '').toString(),
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'STUDENT').toString().toUpperCase(),
      isActive: json['isActive'] != false,
      phone: json['phone']?.toString(),
      avatarUrl: json['avatarUrl']?.toString(),
      studentId: sp?['id']?.toString(),
      teacherId: tp?['id']?.toString(),
      levelId: sp?['levelId']?.toString() ?? levelModel?['id']?.toString(),
      levelCode: levelModel?['code']?.toString() ?? sp?['level']?.toString(),
      notes: sp?['notes']?.toString(),
      parentId: json['parentId']?.toString(),
      isParent: json['isParent'] == true,
      familyRole: json['familyRole']?.toString(),
      totalPoints: (sp?['totalPoints'] as num?)?.toInt() ?? 0,
      coins: (sp?['coins'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

final class AdminLessonBookingItem {
  const AdminLessonBookingItem({
    required this.id,
    required this.studentName,
    required this.teacherName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
    this.studentId,
    this.teacherId,
    this.zoomLink,
    this.teacherNotes,
  });

  final String id;
  final String studentName;
  final String teacherName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String status;
  final String? studentId;
  final String? teacherId;
  final String? zoomLink;
  final String? teacherNotes;

  factory AdminLessonBookingItem.fromJson(Map<String, dynamic> json) {
    final st = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final su = st['user'] is Map<String, dynamic>
        ? st['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final te = json['teacher'] is Map<String, dynamic>
        ? json['teacher'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final tu = te['user'] is Map<String, dynamic>
        ? te['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final sName = '${su['firstName'] ?? ''} ${su['lastName'] ?? ''}'.trim();
    final tName = '${tu['firstName'] ?? ''} ${tu['lastName'] ?? ''}'.trim();
    return AdminLessonBookingItem(
      id: (json['id'] ?? '').toString(),
      studentId: (json['studentId'] ?? st['id'])?.toString(),
      teacherId: (json['teacherId'] ?? te['id'])?.toString(),
      studentName: sName.isEmpty ? 'Student' : sName,
      teacherName: tName.isEmpty ? 'Teacher' : tName,
      scheduledAt:
          DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      status: (json['status'] ?? 'SCHEDULED').toString(),
      zoomLink: json['zoomLink']?.toString(),
      teacherNotes: json['teacherNotes']?.toString(),
    );
  }
}

final class AdminSystemLogItem {
  const AdminSystemLogItem({
    required this.id,
    required this.level,
    required this.action,
    required this.message,
    required this.createdAt,
    this.actorEmail,
    this.method,
    this.path,
    this.statusCode,
    this.durationMs,
  });

  final String id;
  final String level;
  final String action;
  final String message;
  final DateTime createdAt;
  final String? actorEmail;
  final String? method;
  final String? path;
  final int? statusCode;
  final int? durationMs;

  factory AdminSystemLogItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : null;
    return AdminSystemLogItem(
      id: (json['id'] ?? '').toString(),
      level: (json['level'] ?? json['severity'] ?? 'INFO')
          .toString()
          .toUpperCase(),
      action: (json['action'] ?? json['category'] ?? 'EVENT').toString(),
      message: (json['message'] ?? json['details'] ?? '').toString(),
      actorEmail: user?['email']?.toString() ?? json['userEmail']?.toString(),
      method: json['method']?.toString(),
      path: json['path']?.toString(),
      statusCode: (json['statusCode'] as num?)?.toInt(),
      durationMs: (json['durationMs'] as num?)?.toInt(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

class AdminCommandRepository {
  const AdminCommandRepository(this._dio);

  final Dio _dio;

  // ── Overview & Payments ────────────────────────────────────────────────────

  Future<AdminKpiOverview> fetchOverview() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.analyticsOverview,
      );
      final kpis = response.data?['kpis'];
      return AdminKpiOverview(
        rawKpis: kpis is Map<String, dynamic>
            ? kpis
            : const <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  /// Note: `GET /api/v1/payments` returns a **bare JSON array** `Payment[]`.
  Future<List<PaymentReviewItem>> fetchPayments({String? status}) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        ApiEndpoints.payments,
        queryParameters: {if (status != null) 'status': status},
      );
      final raw = response.data;
      if (raw == null) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PaymentReviewItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> approvePayment(String id) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.approvePayment(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> rejectPayment(
    String id, {
    String reason = 'Invalid proof',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.rejectPayment(id),
        data: {'reason': reason},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Users, Student Profile & Family Management ─────────────────────────────

  Future<List<AdminUserItem>> fetchUsers({String? role, String? search}) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.users,
        queryParameters: {
          if (role != null && role != 'ALL') 'role': role,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          'limit': 100,
        },
      );
      final body = response.data;
      final list = body is List
          ? body
          : (body is Map<String, dynamic> && body['users'] is List
                ? body['users'] as List
                : const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(AdminUserItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createUser({
    required String firstName,
    required String lastName,
    required String email,
    required String role,
    String? phone,
    String? password,
    String? packageId,
    String? level,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.users,
        data: {
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim(),
          'role': role,
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (password != null && password.trim().isNotEmpty)
            'password': password.trim(),
          if (packageId != null && packageId.isNotEmpty) 'packageId': packageId,
          if (level != null && level.isNotEmpty) 'level': level,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.userById(userId),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateStudentProfile(
    String userId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.userProfile(userId),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> toggleUserActive({
    required String userId,
    required bool isActive,
  }) async {
    await updateUser(userId, {'isActive': isActive});
  }

  Future<void> deleteUser(String userId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.userById(userId));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<String?> resetUserPassword(
    String userId, {
    String? newPassword,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userResetPassword(userId),
        data: {
          if (newPassword != null && newPassword.trim().isNotEmpty)
            'newPassword': newPassword.trim(),
        },
      );
      return (res.data?['tempPassword'] ?? res.data?['temporaryPassword'])
          ?.toString();
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  /// Verified against `bonusLessonSchema` in `users.controller.ts`:
  /// requires `sessionTypeId` and `quantity` (1..50).
  Future<void> grantBonusLesson({
    required String userId,
    required String sessionTypeId,
    int quantity = 1,
    String reason = 'Admin bonus lesson',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userBonusLesson(userId),
        data: {
          'sessionTypeId': sessionTypeId,
          'quantity': quantity,
          'reason': reason,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> grantCoins({
    required String studentId,
    required int amount,
    String reason = 'Admin reward',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.grantCoins,
        data: {'studentId': studentId, 'amount': amount, 'reason': reason},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<Map<String, dynamic>> fetchFamily(String userId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.userFamily(userId),
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createChild({
    required String parentId,
    required String firstName,
    required String lastName,
    String? email,
    String? phone,
    String? password,
    String familyRole = 'CHILD',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userChildren(parentId),
        data: {
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (password != null && password.trim().isNotEmpty)
            'password': password.trim(),
          'familyRole': familyRole,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> linkFamily({
    required String parentId,
    required String childUserId,
    String familyRole = 'CHILD',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userLinkFamily(parentId),
        data: {'childUserId': childUserId, 'familyRole': familyRole},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> unlinkFamily(String childUserId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.userUnlinkFamily(childUserId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> assignPackageToStudent({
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

  // ── Lessons / Bookings ─────────────────────────────────────────────────────

  Future<List<AdminLessonBookingItem>> fetchAllBookings() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.lessons);
      final raw = res.data?['lessons'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AdminLessonBookingItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> bookLesson({
    required String studentId,
    required String teacherId,
    required DateTime scheduledAt,
    int durationMinutes = 25,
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
          if (zoomLink != null && zoomLink.trim().isNotEmpty)
            'zoomLink': zoomLink.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateLesson(String lessonId, Map<String, dynamic> data) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.lessonById(lessonId),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> completeLesson(String lessonId, {String? teacherNotes}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.completeLesson(lessonId),
        data: {
          if (teacherNotes != null && teacherNotes.trim().isNotEmpty)
            'teacherNotes': teacherNotes.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> cancelBooking(String lessonId, {String? reason}) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.lessonById(lessonId),
        data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Generic List Helper ────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchListEndpoint(
    String path, {
    String? wrapKey,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final res = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      final body = res.data;
      if (body is List) {
        return body.whereType<Map<String, dynamic>>().toList(growable: false);
      }
      if (body is Map<String, dynamic>) {
        if (wrapKey != null && body[wrapKey] is List) {
          return (body[wrapKey] as List)
              .whereType<Map<String, dynamic>>()
              .toList(growable: false);
        }
        for (final value in body.values) {
          if (value is List) {
            return value.whereType<Map<String, dynamic>>().toList(
              growable: false,
            );
          }
        }
      }
      return const [];
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Packages & Coupons CRUD ────────────────────────────────────────────────

  Future<void> createPackage(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.packages, data: data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updatePackage(String id, Map<String, dynamic> data) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.packageById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deletePackage(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.packageById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  /// Verified against `packages.service.ts::createCoupon`:
  /// requires `code`, `discountType` (`PERCENT` | `FIXED`), `discountValue`.
  Future<void> createCoupon({
    required String code,
    required double discountValue,
    String discountType = 'PERCENT',
    int? maxUses,
    double? minSpend,
    String? description,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.coupons,
        data: {
          'code': code.trim().toUpperCase(),
          'discountType': discountType,
          'discountValue': discountValue,
          if (maxUses != null && maxUses > 0) 'maxUses': maxUses,
          if (minSpend != null && minSpend > 0) 'minSpend': minSpend,
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteCoupon(String couponId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.couponById(couponId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Placement Test Submissions Actions ─────────────────────────────────────

  Future<void> allowPlacementRetake(String submissionId) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.placementSubmissionAllowRetake(submissionId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<Map<String, dynamic>> convertPlacementToStudent(
    String submissionId,
  ) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.placementSubmissionConvert(submissionId),
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Content Bank CRUD (Shorts, Games, Homework, Store, Level Exams) ────────

  Future<void> createShort(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.shorts, data: data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateShort(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.shortById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteShort(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.shortById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createGame(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.games, data: data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateGame(String id, Map<String, dynamic> data) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.gameById(id),
        data: data,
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

  Future<void> resetLeaderboardSeason({String? seasonTitle}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.resetSeason,
        data: {
          if (seasonTitle != null && seasonTitle.trim().isNotEmpty)
            'seasonTitle': seasonTitle.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createHomeworkTemplate(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.homeworkTemplates,
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateHomeworkTemplate(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.homeworkTemplateById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteHomeworkTemplate(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.homeworkTemplateById(id),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createStoreItem(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.storeItems,
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateStoreItem(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.storeItemById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteStoreItem(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.storeItemById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createLevelExam(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.levelExams,
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> openLevelExamForStudent(String examId, String studentId) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.openLevelExam(examId, studentId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteLevelExam(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.levelExamById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Reviews & Review Links CRUD ────────────────────────────────────────────

  Future<Map<String, dynamic>> fetchFeedbackAnalytics() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.feedbackAnalytics,
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteLessonFeedback(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.feedbackLessonById(id),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteTeacherSurvey(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.feedbackSurveyById(id),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<Map<String, dynamic>> createReviewLink({
    required String targetUrl,
    String? label,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.reviewLinks,
        data: {
          'targetUrl': targetUrl.trim(),
          if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
        },
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteReviewLink(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.reviewLinkById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Enterprise Config CRUD ─────────────────────────────────────────────────

  Future<void> createLevel(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.levels, data: data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateLevel(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.levelById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteLevel(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.levelById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createLanguage(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.languages, data: data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateLanguage(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.languageById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> toggleLanguage(String id, bool isActive) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.languageToggle(id),
        data: {'isActive': isActive},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteLanguage(String id) async {
    try {
      await _dio.delete<void>(ApiEndpoints.languageById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createSessionType(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.sessionTypes,
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateSessionType(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.sessionTypeById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteSessionType(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.sessionTypeById(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updatePointRule(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.pointRuleById(id),
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<Map<String, dynamic>> fetchRolesMatrix() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.rolesMatrix,
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createRole({
    required String name,
    required String labelEn,
    required String labelHe,
    required List<String> permissionIds,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.roles,
        data: {
          'name': name.trim().toUpperCase(),
          'labelEn': labelEn.trim(),
          'labelHe': labelHe.trim(),
          'permissionIds': permissionIds,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateRolePermissions(
    String roleId,
    List<String> permissionIds,
  ) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.rolePermissions(roleId),
        data: {'permissionIds': permissionIds},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteRole(String roleId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.roleById(roleId));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── Platform Settings, Legal / CMS & Teacher Videos ────────────────────────

  Future<Map<String, dynamic>> fetchSetting(String endpoint) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(endpoint);
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> updateSetting(String endpoint, Map<String, dynamic> data) async {
    try {
      await _dio.put<Map<String, dynamic>>(endpoint, data: data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> createTeacherVideo(Map<String, dynamic> data) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.settingsTeacherVideos,
        data: data,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteTeacherVideo(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.settingsTeacherVideoById(id),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  // ── System: Audit Logs, Maintenance, Broadcasts & Reminders ────────────────

  Future<List<AdminSystemLogItem>> fetchSystemLogs({
    String? level,
    String? search,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.systemLogs,
        queryParameters: {
          if (level != null && level != 'ALL') 'level': level,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          'limit': 80,
        },
      );
      final raw = res.data?['logs'] ?? res.data?['data'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AdminSystemLogItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<Map<String, dynamic>> fetchSystemLogsStats() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.systemLogsStats,
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<Map<String, dynamic>> runSystemMaintenance() async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.systemLogsMaintenance,
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<Map<String, dynamic>> purgeSystemLogs({int days = 30}) async {
    try {
      final res = await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.systemLogsPurge,
        data: {'days': days},
      );
      return res.data ?? const <String, dynamic>{};
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> broadcastNotification({
    required String titleEn,
    required String bodyEn,
    String targetRole = 'ALL',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.notificationsBroadcast,
        data: {
          'titleEn': titleEn.trim(),
          'bodyEn': bodyEn.trim(),
          'title': titleEn.trim(),
          'body': bodyEn.trim(),
          if (targetRole != 'ALL') 'role': targetRole,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> triggerLessonReminders() async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.notificationsTriggerReminders,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

final adminCommandRepositoryProvider = Provider<AdminCommandRepository>((ref) {
  return AdminCommandRepository(ref.watch(dioProvider));
});

final adminOverviewProvider = FutureProvider.autoDispose<AdminKpiOverview>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(adminCommandRepositoryProvider).fetchOverview();
});

final adminPaymentsProvider =
    FutureProvider.autoDispose<List<PaymentReviewItem>>((ref) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(adminCommandRepositoryProvider).fetchPayments();
    });

final adminUsersProvider = FutureProvider.autoDispose<List<AdminUserItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(adminCommandRepositoryProvider).fetchUsers();
});

final adminBookingsProvider =
    FutureProvider.autoDispose<List<AdminLessonBookingItem>>((ref) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(adminCommandRepositoryProvider).fetchAllBookings();
    });

final adminSystemLogsProvider =
    FutureProvider.autoDispose<List<AdminSystemLogItem>>((ref) {
      ref.cacheFor(const Duration(minutes: 1));
      return ref.read(adminCommandRepositoryProvider).fetchSystemLogs();
    });

final adminSystemLogsStatsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
      ref.cacheFor(const Duration(minutes: 1));
      return ref.read(adminCommandRepositoryProvider).fetchSystemLogsStats();
    });

final adminFeedbackAnalyticsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(adminCommandRepositoryProvider).fetchFeedbackAnalytics();
    });

final adminRolesMatrixProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(adminCommandRepositoryProvider).fetchRolesMatrix();
    });

final adminEndpointListProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, ({String endpoint, String? wrapKey})>((
      ref,
      params,
    ) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref
          .read(adminCommandRepositoryProvider)
          .fetchListEndpoint(params.endpoint, wrapKey: params.wrapKey);
    });
