import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/providers/core_providers.dart';

final class PlacementAssessmentItem {
  const PlacementAssessmentItem({
    required this.id,
    required this.slug,
    required this.title,
    required this.targetLanguage,
    required this.durationMinutes,
    required this.maxMistakes,
    this.titleHe,
    this.titleAr,
  });

  final String id;
  final String slug;
  final String title;
  final String? titleHe;
  final String? titleAr;
  final String targetLanguage;
  final int durationMinutes;
  final int maxMistakes;

  String localizedTitle(String languageCode) {
    if (languageCode == 'he' && (titleHe ?? '').isNotEmpty) return titleHe!;
    if (languageCode == 'ar' && (titleAr ?? '').isNotEmpty) return titleAr!;
    return title;
  }

  factory PlacementAssessmentItem.fromJson(Map<String, dynamic> json) {
    return PlacementAssessmentItem(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      title: (json['title'] ?? 'Placement Test').toString(),
      titleHe: json['titleHe']?.toString(),
      titleAr: json['titleAr']?.toString(),
      targetLanguage: (json['targetLanguage'] ?? 'en').toString(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 20,
      maxMistakes: (json['maxMistakes'] as num?)?.toInt() ?? 4,
    );
  }
}

final class PlacementQuestionItem {
  const PlacementQuestionItem({
    required this.id,
    required this.orderNumber,
    required this.questionText,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.level,
  });

  final String id;
  final int orderNumber;
  final String questionText;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final String level;

  Map<String, String> get options => {
    'A': optionA,
    'B': optionB,
    'C': optionC,
    'D': optionD,
  };

  factory PlacementQuestionItem.fromJson(Map<String, dynamic> json) {
    return PlacementQuestionItem(
      id: (json['id'] ?? '').toString(),
      orderNumber: (json['orderNumber'] as num?)?.toInt() ?? 1,
      questionText: (json['questionText'] ?? '').toString(),
      optionA: (json['optionA'] ?? '').toString(),
      optionB: (json['optionB'] ?? '').toString(),
      optionC: (json['optionC'] ?? '').toString(),
      optionD: (json['optionD'] ?? '').toString(),
      level: (json['level'] ?? 'A1').toString(),
    );
  }
}

final class PlacementResult {
  const PlacementResult({
    required this.evaluatedLevel,
    required this.score,
    required this.totalQuestions,
    required this.stoppedEarly,
  });

  final String evaluatedLevel;
  final int score;
  final int totalQuestions;
  final bool stoppedEarly;

  factory PlacementResult.fromJson(Map<String, dynamic> json) {
    final sub = json['submission'] is Map<String, dynamic>
        ? json['submission'] as Map<String, dynamic>
        : json;
    return PlacementResult(
      evaluatedLevel: (sub['evaluatedLevel'] ?? 'A1').toString(),
      score: (sub['score'] as num?)?.toInt() ?? 0,
      totalQuestions: (sub['totalQuestions'] as num?)?.toInt() ?? 36,
      stoppedEarly: sub['stoppedEarly'] == true,
    );
  }
}

class PlacementTestRepository {
  const PlacementTestRepository(this._dio);

  final Dio _dio;

  Future<List<PlacementAssessmentItem>> fetchAssessments() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.placementAssessments,
      );
      final raw = response.data?['assessments'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PlacementAssessmentItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<PlacementQuestionItem>> fetchQuestions(
    String assessmentId,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.placementQuestions,
        queryParameters: {'assessmentId': assessmentId},
      );
      final raw = response.data?['questions'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PlacementQuestionItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<bool> checkAnswer({
    required String assessmentId,
    required String questionId,
    required int orderNumber,
    required String selectedOption,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.placementCheckAnswer,
        data: {
          'assessmentId': assessmentId,
          'questionId': questionId,
          'orderNumber': orderNumber,
          'selectedOption': selectedOption,
        },
      );
      return response.data?['isCorrect'] == true;
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<PlacementResult> submit({
    required String assessmentId,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String nativeLanguage,
    required int timeSpentSeconds,
    required List<Map<String, dynamic>> answers,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.placementSubmit,
        data: {
          'assessmentId': assessmentId,
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'nativeLanguage': nativeLanguage,
          'timeSpentSeconds': timeSpentSeconds,
          'answers': answers,
        },
      );
      return PlacementResult.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

final placementTestRepositoryProvider = Provider<PlacementTestRepository>((
  ref,
) {
  return PlacementTestRepository(ref.watch(dioProvider));
});

final placementAssessmentsProvider =
    FutureProvider.autoDispose<List<PlacementAssessmentItem>>((ref) {
      return ref.read(placementTestRepositoryProvider).fetchAssessments();
    });
