import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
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
    FocusManager.instance.primaryFocus?.unfocus();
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
    final confirmed = await showEngrewGlassConfirmDialog(
      context: context,
      title: l10n.signOutConfirmTitle,
      message: l10n.signOutConfirmBody,
      confirmLabel: l10n.signOut,
      cancelLabel: l10n.cancel,
      icon: Icons.logout_rounded,
      isDestructive: true,
    );
    if (confirmed == true && mounted) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    const requiredPhrase = 'i need to delete my account';
    final pwCtrl = TextEditingController();
    final phraseCtrl = TextEditingController();
    final l10n = AppLocalizations.of(context);
    bool hidePassword = true;
    String? inlineError;

    final password = await showEngrewGlassDialog<String>(
      context: context,
      title: 'Delete My Account',
      message: 'This action is permanent and will deactivate your account, revoke all active sessions, and remove your access.',
      icon: Icons.warning_amber_rounded,
      isDestructive: true,
      cancelLabel: l10n.cancel,
      confirmLabel: 'Delete',
      content: StatefulBuilder(
        builder: (ctx, setModalState) {
          final phraseMatches =
              phraseCtrl.text.trim().toLowerCase() == requiredPhrase;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: pwCtrl,
                obscureText: hidePassword,
                onChanged: (_) => setModalState(() => inlineError = null),
                decoration: InputDecoration(
                  labelText: l10n.passwordLabel,
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                    ),
                    onPressed: () =>
                        setModalState(() => hidePassword = !hidePassword),
                  ),
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),
              Text(
                'Type "$requiredPhrase" to confirm:',
                style: Theme.of(ctx).textTheme.labelSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: phraseCtrl,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) => setModalState(() => inlineError = null),
                decoration: InputDecoration(
                  hintText: requiredPhrase,
                  prefixIcon: Icon(
                    phraseMatches
                        ? Icons.check_circle_rounded
                        : Icons.edit_outlined,
                    size: 18,
                    color: phraseMatches ? EngrewColors.liveLight : null,
                  ),
                ),
              ),
              if (inlineError != null) ...[
                const SizedBox(height: EngrewSpacing.sm),
                Text(
                  inlineError!,
                  style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                    color: const Color(0xFFEF4444),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          );
        },
      ),
      onConfirm: (ctx) {
        final pw = pwCtrl.text.trim();
        final phrase = phraseCtrl.text.trim().toLowerCase();
        if (pw.isEmpty || phrase != requiredPhrase) {
          HapticFeedback.heavyImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                pw.isEmpty
                    ? 'Please enter your account password.'
                    : 'Please type "$requiredPhrase" exactly.',
              ),
            ),
          );
          return;
        }
        Navigator.of(ctx).pop(pw);
      },
    );
    pwCtrl.dispose();
    phraseCtrl.dispose();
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
    final isDark = theme.brightness == Brightness.dark;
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
                borderRadius: 28,
                padding: const EdgeInsets.all(EngrewSpacing.xl),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF6DE96), Color(0xFFD4AF37)],
                        ),
                      ),
                      child: EngrewAdaptiveImage(
                        src: user.avatarUrl,
                        size: 84,
                        apiOrigin: apiOrigin,
                        fallbackName: user.firstName,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),
                    Text(
                      user.fullName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.65)
                            : EngrewColors.slate600,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(EngrewRadii.pill),
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.16),
                        border: Border.all(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        user.role.apiValue,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: EngrewColors.goldText(theme.brightness),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),

              // Personal Info Form Glass Card
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 24,
                padding: const EdgeInsets.all(EngrewSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Personal Information',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _ProfileField(
                            controller: _firstNameCtrl,
                            label: l10n.firstNameLabel,
                            icon: Icons.badge_outlined,
                          ),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        Expanded(
                          child: _ProfileField(
                            controller: _lastNameCtrl,
                            label: l10n.lastNameLabel,
                            icon: Icons.person_outline_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.lg),
                    EngrewButton(
                      label: l10n.save,
                      icon: Icons.check_rounded,
                      isLoading: _saving,
                      onPressed: _saveProfile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),

              // Segmented Language & Appearance Glass Card
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 24,
                padding: const EdgeInsets.all(EngrewSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.language_rounded,
                          size: 18,
                          color: isDark
                              ? EngrewColors.teal300
                              : EngrewColors.teal700,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.languageLabel,
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    _GlassSegmentedRow<String>(
                      selected: activeLocale.languageCode,
                      options: const [
                        (value: 'en', label: 'English'),
                        (value: 'he', label: 'עברית'),
                        (value: 'ar', label: 'العربية'),
                      ],
                      onChanged: (code) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(authControllerProvider.notifier)
                            .updateProfile(languagePref: code);
                      },
                    ),
                    const SizedBox(height: EngrewSpacing.lg),
                    Row(
                      children: [
                        Icon(
                          Icons.brightness_6_rounded,
                          size: 18,
                          color: const Color(0xFFF6DE96),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.themeLabel,
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    _GlassSegmentedRow<ThemeMode>(
                      selected: activeThemeMode,
                      options: [
                        (value: ThemeMode.system, label: l10n.themeSystem),
                        (value: ThemeMode.light, label: l10n.themeLight),
                        (value: ThemeMode.dark, label: l10n.themeDark),
                      ],
                      onChanged: (mode) {
                        HapticFeedback.selectionClick();
                        ref.read(themeModeProvider.notifier).setThemeMode(mode);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),

              // Account & Security Actions Glass Card
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 24,
                padding: const EdgeInsets.symmetric(
                  horizontal: EngrewSpacing.sm,
                  vertical: EngrewSpacing.xs,
                ),
                child: Column(
                  children: [
                    _SettingsActionTile(
                      icon: Icons.lock_reset_rounded,
                      iconColor: const Color(0xFFF6DE96),
                      title: l10n.changePassword,
                      subtitle: 'Update your account password',
                      onTap: () => context.push(AppRoutes.forceChangePassword),
                    ),
                    Divider(
                      height: 1,
                      indent: 60,
                      endIndent: 16,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : EngrewColors.slate200,
                    ),
                    _SettingsActionTile(
                      icon: Icons.logout_rounded,
                      iconColor: theme.colorScheme.error,
                      title: l10n.signOut,
                      titleColor: theme.colorScheme.error,
                      onTap: _confirmSignOut,
                    ),
                    Divider(
                      height: 1,
                      indent: 60,
                      endIndent: 16,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : EngrewColors.slate200,
                    ),
                    _SettingsActionTile(
                      icon: Icons.delete_forever_outlined,
                      iconColor: theme.colorScheme.error,
                      title: 'Delete Account',
                      titleColor: theme.colorScheme.error,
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

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.controller,
    required this.label,
    required this.icon,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      controller: controller,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.72),
        prefixIcon: Icon(icon, size: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : EngrewColors.slate200,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : EngrewColors.slate200,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1.3),
        ),
      ),
    );
  }
}

class _GlassSegmentedRow<T> extends StatelessWidget {
  const _GlassSegmentedRow({
    required this.selected,
    required this.options,
    required this.onChanged,
  });

  final T selected;
  final List<({T value, String label})> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(EngrewRadii.pill),
        color: isDark
            ? Colors.white.withValues(alpha: 0.07)
            : EngrewColors.teal900.withValues(alpha: 0.06),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        children: [
          for (final opt in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(opt.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(EngrewRadii.pill),
                    color: opt.value == selected
                        ? EngrewColors.olive500
                        : Colors.transparent,
                    boxShadow: opt.value == selected
                        ? [
                            BoxShadow(
                              color: EngrewColors.olive500.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    opt.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: opt.value == selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: opt.value == selected
                          ? Colors.white
                          : (isDark
                                ? Colors.white.withValues(alpha: 0.78)
                                : EngrewColors.slate600),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingsActionTile extends StatelessWidget {
  const _SettingsActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.titleColor,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Color? titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: EngrewSpacing.sm,
        vertical: 2,
      ),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: iconColor.withValues(alpha: isDark ? 0.18 : 0.12),
        ),
        child: Icon(icon, size: 20, color: iconColor),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: titleColor, fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.55)
                    : EngrewColors.slate400,
              ),
            )
          : null,
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: isDark
            ? Colors.white.withValues(alpha: 0.4)
            : EngrewColors.slate400,
      ),
      onTap: onTap,
    );
  }
}
