import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/storage/secure_token_store.dart';
import '../../data/auth_repository.dart';
import '../../domain/entities/auth_user.dart';

/// Sealed authentication state driving `GoRouter` redirects and role shells.
sealed class AuthState {
  const AuthState();
}

final class AuthInitializing extends AuthState {
  const AuthInitializing();
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.sessionExpired = false});
  final bool sessionExpired;
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final AuthUser user;
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider));
});

/// Central reactive authentication controller (restore, login, logout,
/// mandatory password change, profile update, and family token swap).
final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final tokenStore = ref.read(secureTokenStoreProvider);
    final hasToken = (tokenStore.accessToken ?? '').isNotEmpty;
    if (!hasToken) {
      return const AuthUnauthenticated();
    }
    Future.microtask(restoreSession);
    return const AuthInitializing();
  }

  /// Hydrates `/auth/me` when a stored token bundle exists at app launch.
  Future<void> restoreSession() async {
    try {
      final user = await ref.read(authRepositoryProvider).getCurrentUser();
      await ref.read(localeProvider.notifier).setLocaleCode(user.languagePref);
      state = AuthAuthenticated(user);
    } on UnauthorizedFailure {
      await _clearLocalSession(sessionExpired: true);
    } on AppFailure {
      // Transient offline startup: remain unauthenticated only if no user known.
      if (state is AuthInitializing) {
        await _clearLocalSession(sessionExpired: false);
      }
    }
  }

  Future<void> login({required String email, required String password}) async {
    final result = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    await ref
        .read(secureTokenStoreProvider)
        .saveTokens(
          AuthTokenBundle(
            accessToken: result.accessToken,
            refreshToken: result.refreshToken,
            activeUserId: result.user.id,
            parentRootUserId: result.user.isParent ? result.user.id : null,
          ),
        );
    await ref
        .read(localeProvider.notifier)
        .setLocaleCode(result.user.languagePref);
    state = AuthAuthenticated(result.user);
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .changePassword(oldPassword: oldPassword, newPassword: newPassword);
    final current = state;
    if (current is AuthAuthenticated) {
      state = AuthAuthenticated(current.user.copyWith(mustChangePw: false));
    }
  }

  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? languagePref,
    String? avatarUrl,
  }) async {
    final updated = await ref
        .read(authRepositoryProvider)
        .updateProfile(
          firstName: firstName,
          lastName: lastName,
          languagePref: languagePref,
          avatarUrl: avatarUrl,
        );
    if (languagePref != null) {
      await ref.read(localeProvider.notifier).setLocaleCode(languagePref);
    }
    state = AuthAuthenticated(updated);
  }

  /// Applies a switched family member session returned by `POST /students/family/switch/:id`.
  ///
  /// Uses the target member's `refreshToken` when provided by backend (`BE-03`);
  /// otherwise preserves existing refresh token until `BE-03` deploys.
  Future<void> applySwitchedFamilyUser({
    required AuthUser targetUser,
    required String accessToken,
    String? refreshToken,
  }) async {
    final tokenStore = ref.read(secureTokenStoreProvider);
    final existingRefresh = tokenStore.refreshToken ?? '';
    await tokenStore.saveTokens(
      AuthTokenBundle(
        accessToken: accessToken,
        refreshToken: (refreshToken != null && refreshToken.isNotEmpty)
            ? refreshToken
            : existingRefresh,
        activeUserId: targetUser.id,
        parentRootUserId: tokenStore.parentRootUserId,
      ),
    );
    await ref
        .read(localeProvider.notifier)
        .setLocaleCode(targetUser.languagePref);
    state = AuthAuthenticated(targetUser);
  }

  Future<void> logout() async {
    final tokenStore = ref.read(secureTokenStoreProvider);
    final refreshToken = tokenStore.refreshToken;
    await ref.read(authRepositoryProvider).logout(refreshToken: refreshToken);
    await _clearLocalSession(sessionExpired: false);
  }

  Future<void> deleteMyAccount({required String password}) async {
    await ref.read(authRepositoryProvider).deleteMyAccount(password: password);
    await _clearLocalSession(sessionExpired: false);
  }

  Future<void> handleSessionExpired() =>
      _clearLocalSession(sessionExpired: true);

  Future<void> _clearLocalSession({required bool sessionExpired}) async {
    final tokenStore = ref.read(secureTokenStoreProvider);
    final activeUserId = tokenStore.activeUserId;
    if (activeUserId != null && activeUserId.isNotEmpty) {
      await ref.read(appDatabaseProvider).clearUserScope(activeUserId);
    }
    await tokenStore.clear();
    state = AuthUnauthenticated(sessionExpired: sessionExpired);
  }
}
