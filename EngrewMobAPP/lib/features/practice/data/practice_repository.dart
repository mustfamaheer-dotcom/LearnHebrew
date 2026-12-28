import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../domain/entities/practice_models.dart';

/// Repository for Shorts, Games, Store (bare array!), Leaderboard, and
/// Interactive Homework Solving.
class PracticeRepository {
  const PracticeRepository(this._dio);

  final Dio _dio;

  Future<List<PracticeShortItem>> fetchShorts() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.shorts,
      );
      final raw = response.data?['shorts'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PracticeShortItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> interactWithShort({
    required String shortId,
    bool? isLiked,
    bool? isSaved,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.shortInteract(shortId),
        data: {
          if (isLiked != null) 'isLiked': isLiked,
          if (isSaved != null) 'isSaved': isSaved,
        },
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> trackShortView(String shortId) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.shortView(shortId));
    } on DioException {
      // Non-blocking view counter.
    }
  }

  Future<List<GameItem>> fetchGames() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.games);
      final raw = response.data?['games'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(GameItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<int> submitGamePlay({
    required String gameId,
    required int score,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.gamePlay(gameId),
        data: {'score': score.clamp(0, 100), 'completed': true},
      );
      return (response.data?['pointsEarned'] as num?)?.toInt() ?? 0;
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  /// Note: `GET /api/v1/store/items` returns a **bare JSON array** `StoreItem[]`.
  Future<List<StoreCosmeticItem>> fetchStoreItems() async {
    try {
      final response = await _dio.get<List<dynamic>>(ApiEndpoints.storeItems);
      final raw = response.data;
      if (raw == null) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(StoreCosmeticItem.fromJson)
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<int> fetchMyCoins() async {
    final summary = await fetchMyCoinsSummary();
    return summary.coins;
  }

  Future<CoinsWalletSummary> fetchMyCoinsSummary() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.myCoins,
      );
      return CoinsWalletSummary.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> redeemStoreItem(String storeItemId) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.redeemStoreItem,
        data: {'storeItemId': storeItemId},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<List<LeaderboardEntry>> fetchLeaderboard({
    String period = 'all_time',
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.leaderboard,
        queryParameters: {'period': period},
      );
      final raw = response.data?['leaderboard'];
      if (raw is! List) return const [];
      return [
        for (var i = 0; i < raw.length; i++)
          if (raw[i] is Map<String, dynamic>)
            LeaderboardEntry.fromJson(raw[i] as Map<String, dynamic>, i),
      ];
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}
