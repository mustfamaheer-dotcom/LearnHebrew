import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/permission_codes.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/family_repository.dart';
import '../../domain/entities/family_profile.dart';

final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  return FamilyRepository(ref.watch(dioProvider));
});

/// Loads linked family household members for authenticated `STUDENT` accounts.
final familyOverviewProvider = FutureProvider.autoDispose<FamilyOverview>((
  ref,
) async {
  final authState = ref.watch(authControllerProvider);
  if (authState is! AuthAuthenticated ||
      authState.user.role != UserRole.student) {
    return FamilyOverview.empty;
  }
  return ref.read(familyRepositoryProvider).getFamilyProfiles();
});

/// Switches active family member token & auth session cleanly.
final familySwitchActionProvider = Provider<Future<void> Function(String)>((
  ref,
) {
  return (String targetUserId) async {
    final result = await ref
        .read(familyRepositoryProvider)
        .switchProfile(targetUserId);
    await ref
        .read(authControllerProvider.notifier)
        .applySwitchedFamilyUser(
          targetUser: result.user,
          accessToken: result.token,
          refreshToken: result.refreshToken,
        );
  };
});
