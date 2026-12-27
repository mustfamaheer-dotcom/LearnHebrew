import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/cache_for_extension.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/student_core_repository.dart';
import '../../domain/entities/student_models.dart';

final studentCoreRepositoryProvider = Provider<StudentCoreRepository>((ref) {
  return StudentCoreRepository(
    dio: ref.watch(dioProvider),
    database: ref.watch(appDatabaseProvider),
  );
});

/// Automatically refreshes when the active user switches (e.g. Family Switch!).
final studentDashboardProvider =
    FutureProvider.autoDispose<StudentDashboardData>((ref) async {
      ref.cacheFor(const Duration(minutes: 2));
      final authState = ref.watch(authControllerProvider);
      if (authState is! AuthAuthenticated) {
        throw StateError('Student dashboard requires authenticated user.');
      }
      return ref
          .read(studentCoreRepositoryProvider)
          .fetchDashboard(authState.user.studentLookupId);
    });

final studentLessonsProvider = FutureProvider.autoDispose<List<LessonSummary>>((
  ref,
) async {
  ref.cacheFor(const Duration(minutes: 2));
  final authState = ref.watch(authControllerProvider);
  if (authState is! AuthAuthenticated) return const [];
  return ref
      .read(studentCoreRepositoryProvider)
      .fetchLessons(authState.user.studentLookupId);
});

final studentWalletProvider = FutureProvider.autoDispose<WalletOverview>((
  ref,
) async {
  ref.cacheFor(const Duration(minutes: 2));
  final authState = ref.watch(authControllerProvider);
  if (authState is! AuthAuthenticated) {
    return const WalletOverview(
      deposited: 0,
      spent: 0,
      refunded: 0,
      transactions: [],
    );
  }
  return ref
      .read(studentCoreRepositoryProvider)
      .fetchTransactions(authState.user.studentLookupId);
});

final openTeacherSlotsProvider =
    FutureProvider.autoDispose<List<TeacherOpenSlot>>((ref) async {
      ref.cacheFor(const Duration(minutes: 2));
      return ref.read(studentCoreRepositoryProvider).fetchOpenTeacherSlots();
    });
