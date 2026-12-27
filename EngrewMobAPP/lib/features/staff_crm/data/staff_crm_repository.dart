import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/cache_for_extension.dart';
import '../../../core/providers/core_providers.dart';

final class FreeTrialItem {
  const FreeTrialItem({
    required this.id,
    required this.studentName,
    required this.studentPhone,
    required this.targetLanguage,
    required this.status,
    required this.scheduledAt,
    this.notes,
  });

  final String id;
  final String studentName;
  final String studentPhone;
  final String targetLanguage;
  final String status;
  final DateTime scheduledAt;
  final String? notes;

  factory FreeTrialItem.fromJson(Map<String, dynamic> json) {
    return FreeTrialItem(
      id: (json['id'] ?? '').toString(),
      studentName: (json['studentName'] ?? 'Lead').toString(),
      studentPhone: (json['studentPhone'] ?? '').toString(),
      targetLanguage: (json['targetLanguage'] ?? 'en').toString(),
      status: (json['status'] ?? 'SCHEDULED').toString(),
      scheduledAt:
          DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      notes: json['notes']?.toString(),
    );
  }
}

class StaffCrmRepository {
  const StaffCrmRepository(this._dio);

  final Dio _dio;

  Future<List<FreeTrialItem>> fetchFreeTrials() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.freeTrials,
      );
      final raw = response.data?['trials'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(FreeTrialItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> convertTrial(String id) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.freeTrialConvert(id));
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

final staffCrmRepositoryProvider = Provider<StaffCrmRepository>((ref) {
  return StaffCrmRepository(ref.watch(dioProvider));
});

final freeTrialsProvider = FutureProvider.autoDispose<List<FreeTrialItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(staffCrmRepositoryProvider).fetchFreeTrials();
});
