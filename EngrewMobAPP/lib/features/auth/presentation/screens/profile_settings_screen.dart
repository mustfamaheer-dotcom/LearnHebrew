import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../providers/auth_controller.dart';

/// Modern **Liquid Glass** Profile, Preferences & Security Screen (`S52`).
class ProfileSettingsScreen extends ConsumerStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  bool _saving = false;
  bool _initialized = false;

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            firstName: _firstNameCtrl.text,
            lastName: _lastNameCtrl.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).profileUpdated)),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmSignOut() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.signOutConfirmTitle),
        content: Text(l10n.signOutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final pwCtrl = TextEditingController();
    final l10n = AppLocalizations.of(context);
    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your password to permanently deactivate your account and revoke all sessions.',
            ),
            const SizedBox(height: EngrewSpacing.md),
            TextField(
              controller: pwCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.passwordLabel),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(pwCtrl.text),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    pwCtrl.dispose();
    if (password == null || password.isEmpty || !mounted) return;
    try {
      await ref
          .read(authControllerProvider.notifier)
          .deleteMyAccount(password: password);
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final activeLocale = ref.watch(localeProvider);
    final activeThemeMode = ref.watch(themeModeProvider);

    if (authState is! AuthAuthenticated) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = authState.user;
    if (!_initialized) {
      _firstNameCtrl.text = user.firstName;
      _lastNameCtrl.text = user.lastName;
      _initialized = true;
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.profileTitle),
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.sm,
              EngrewSpacing.lg,
              140,
            ),
            children: [
              // Avatar Hero Glass Card
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 26,
                padding: const EdgeInsets.all(EngrewSpacing.xl),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFFF6DE96), Color(0xFFD4AF37)],
                        ),
                      ),
                      child: EngrewAdaptiveImage(
                        src: user.avatarUrl,
                        size: 80,
                        apiOrigin: apiOrigin,
                        fallbackName: user.firstName,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    Text(user.fullName, style: theme.textTheme.titleLarge),
                    Text(user.email, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: EngrewSpacing.xs),
                    Chip(
                      label: Text(user.role.apiValue),
                      side: BorderSide(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),

              // Name Form Glass Card
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 24,
                padding: const EdgeInsets.all(EngrewSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _firstNameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.firstNameLabel,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),
                    TextField(
                      controller: _lastNameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.lastNameLabel,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.lg),
                    EngrewButton(
                      label: l10n.save,
                      isLoading: _saving,
                      onPressed: _saveProfile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),

              // Language & Theme Glass Card
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 24,
                padding: const EdgeInsets.all(EngrewSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.languageLabel, style: theme.textTheme.labelLarge),
                    const SizedBox(height: EngrewSpacing.sm),
                    Wrap(
                      spacing: EngrewSpacing.sm,
                      children: [
                        ChoiceChip(
                          label: const Text('English'),
                          selected: activeLocale.languageCode == 'en',
                          onSelected: (_) => ref
                              .read(authControllerProvider.notifier)
                              .updateProfile(languagePref: 'en'),
                        ),
                        ChoiceChip(
                          label: const Text('עברית'),
                          selected: activeLocale.languageCode == 'he',
                          onSelected: (_) => ref
                              .read(authControllerProvider.notifier)
                              .updateProfile(languagePref: 'he'),
                        ),
                        ChoiceChip(
                          label: const Text('العربية'),
                          selected: activeLocale.languageCode == 'ar',
                          onSelected: (_) => ref
                              .read(authControllerProvider.notifier)
                              .updateProfile(languagePref: 'ar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.lg),
                    Text(l10n.themeLabel, style: theme.textTheme.labelLarge),
                    const SizedBox(height: EngrewSpacing.sm),
                    Wrap(
                      spacing: EngrewSpacing.sm,
                      children: [
                        ChoiceChip(
                          label: Text(l10n.themeSystem),
                          selected: activeThemeMode == ThemeMode.system,
                          onSelected: (_) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.system),
                        ),
                        ChoiceChip(
                          label: Text(l10n.themeLight),
                          selected: activeThemeMode == ThemeMode.light,
                          onSelected: (_) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.light),
                        ),
                        ChoiceChip(
                          label: Text(l10n.themeDark),
                          selected: activeThemeMode == ThemeMode.dark,
                          onSelected: (_) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.dark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),

              // Security Actions Glass Card
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 24,
                padding: const EdgeInsets.all(EngrewSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.lock_reset_rounded),
                      title: Text(l10n.changePassword),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push(AppRoutes.forceChangePassword),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.logout_rounded,
                        color: theme.colorScheme.error,
                      ),
                      title: Text(
                        l10n.signOut,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      onTap: _confirmSignOut,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: theme.colorScheme.error,
                      ),
                      title: Text(
                        'Delete Account',
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      onTap: _confirmDeleteAccount,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
