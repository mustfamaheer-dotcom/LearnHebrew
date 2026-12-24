import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/core_providers.dart';

final class PaymentReviewItem {
  const PaymentReviewItem({
    required this.id,
    required this.studentName,
    required this.packageName,
    required this.status,
    required this.screenshotUrl,
    required this.createdAt,
    this.notes,
  });

  final String id;
  final String studentName;
  final String packageName;
  final String status;
  final String screenshotUrl;
  final DateTime createdAt;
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

  List<MapEntry<String, String>> get entries {
    return rawKpis.entries
        .take(8)
        .map((e) => MapEntry(e.key, '${e.value}'))
        .toList(growable: false);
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
}

final adminCommandRepositoryProvider = Provider<AdminCommandRepository>((ref) {
  return AdminCommandRepository(ref.watch(dioProvider));
});

final adminOverviewProvider = FutureProvider.autoDispose<AdminKpiOverview>((
  ref,
) {
  return ref.read(adminCommandRepositoryProvider).fetchOverview();
});

final adminPaymentsProvider =
    FutureProvider.autoDispose<List<PaymentReviewItem>>((ref) {
      return ref.read(adminCommandRepositoryProvider).fetchPayments();
    });
