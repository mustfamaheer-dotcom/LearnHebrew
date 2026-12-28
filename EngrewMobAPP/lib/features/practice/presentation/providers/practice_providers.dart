import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/cache_for_extension.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/practice_repository.dart';
import '../../domain/entities/practice_models.dart';

final practiceRepositoryProvider = Provider<PracticeRepository>((ref) {
  return PracticeRepository(ref.watch(dioProvider));
});

final shortsFeedProvider = FutureProvider.autoDispose<List<PracticeShortItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 3));
  return ref.read(practiceRepositoryProvider).fetchShorts();
});

final gamesCatalogProvider = FutureProvider.autoDispose<List<GameItem>>((ref) {
  ref.cacheFor(const Duration(minutes: 5));
  return ref.read(practiceRepositoryProvider).fetchGames();
});

final storeItemsProvider = FutureProvider.autoDispose<List<StoreCosmeticItem>>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 5));
  return ref.read(practiceRepositoryProvider).fetchStoreItems();
});

final myCoinsProvider = FutureProvider.autoDispose<int>((ref) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(practiceRepositoryProvider).fetchMyCoins();
});

final myCoinsSummaryProvider = FutureProvider.autoDispose<CoinsWalletSummary>((
  ref,
) {
  ref.cacheFor(const Duration(minutes: 2));
  return ref.read(practiceRepositoryProvider).fetchMyCoinsSummary();
});

final leaderboardProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, String>((ref, period) {
      ref.cacheFor(const Duration(minutes: 2));
      return ref
          .read(practiceRepositoryProvider)
          .fetchLeaderboard(period: period);
    });
