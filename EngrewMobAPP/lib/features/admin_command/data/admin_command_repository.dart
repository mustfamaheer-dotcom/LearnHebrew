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
    this.levelCode,
    this.totalPoints = 0,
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
  final String? levelCode;
  final int totalPoints;
  final DateTime? createdAt;

  String get fullName => '$firstName $lastName'.trim();

  factory AdminUserItem.fromJson(Map<String, dynamic> json) {
    final sp = json['studentProfile'] is Map<String, dynamic>
        ? json['studentProfile'] as Map<String, dynamic>
        : (json['student'] is Map<String, dynamic>
              ? json['student'] as Map<String, dynamic>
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
      levelCode: levelModel?['code']?.toString() ?? sp?['level']?.toString(),
      totalPoints: (sp?['totalPoints'] as num?)?.toInt() ?? 0,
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
    this.zoomLink,
  });

  final String id;
  final String studentName;
  final String teacherName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String status;
  final String? zoomLink;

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
      studentName: sName.isEmpty ? 'Student' : sName,
      teacherName: tName.isEmpty ? 'Teacher' : tName,
      scheduledAt:
          DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      status: (json['status'] ?? 'SCHEDULED').toString(),
      zoomLink: json['zoomLink']?.toString(),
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
  });

  final String id;
  final String level;
  final String action;
  final String message;
  final DateTime createdAt;
  final String? actorEmail;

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
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

class AdminCommandRepository {
  const AdminCommandRepository(this._dio);

  final Dio _dio;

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

  // ── Users & CRM Management ─────────────────────────────────────────────────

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
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> toggleUserActive({
    required String userId,
    required bool isActive,
  }) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.userById(userId),
        data: {'isActive': isActive},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(ApiEndpoints.userById(userId));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<String?> resetUserPassword(String userId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userResetPassword(userId),
      );
      return (res.data?['tempPassword'] ?? res.data?['temporaryPassword'])
          ?.toString();
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> grantBonusCredits({
    required String userId,
    required int credits,
    String reason = 'Admin bonus',
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.userBonusLesson(userId),
        data: {'lessons': credits, 'count': credits, 'reason': reason},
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

  // ── Ops: Bookings, Teachers, Placement, Packages/Coupons, Content, Reviews ─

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

  Future<void> cancelBooking(String lessonId) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.lessonById(lessonId),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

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

  Future<void> createCoupon({
    required String code,
    required double discountPercent,
    int maxUses = 100,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.coupons,
        data: {
          'code': code.trim().toUpperCase(),
          'discountPercent': discountPercent,
          'maxUses': maxUses,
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

  // ── System: Audit Logs, Broadcast Notifications, Reminders ────────────────

  Future<List<AdminSystemLogItem>> fetchSystemLogs({String? level}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.systemLogs,
        queryParameters: {
          if (level != null && level != 'ALL') 'level': level,
          'limit': 60,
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
