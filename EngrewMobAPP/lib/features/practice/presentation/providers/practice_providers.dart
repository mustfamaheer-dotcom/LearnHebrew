import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/practice_repository.dart';
import '../../domain/entities/practice_models.dart';

final practiceRepositoryProvider = Provider<PracticeRepository>((ref) {
  return PracticeRepository(ref.watch(dioProvider));
});

final shortsFeedProvider = FutureProvider.autoDispose<List<PracticeShortItem>>((
  ref,
) {
  return ref.read(practiceRepositoryProvider).fetchShorts();
});

final gamesCatalogProvider = FutureProvider.autoDispose<List<GameItem>>((ref) {
  return ref.read(practiceRepositoryProvider).fetchGames();
});

final storeItemsProvider = FutureProvider.autoDispose<List<StoreCosmeticItem>>((
  ref,
) {
  return ref.read(practiceRepositoryProvider).fetchStoreItems();
});

final myCoinsProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.read(practiceRepositoryProvider).fetchMyCoins();
});

final leaderboardProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, String>((ref, period) {
      return ref
          .read(practiceRepositoryProvider)
          .fetchLeaderboard(period: period);
    });
