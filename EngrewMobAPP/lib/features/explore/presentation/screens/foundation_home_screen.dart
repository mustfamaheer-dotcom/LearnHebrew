import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/connectivity_monitor.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';

/// Phase 1 Foundation Explore Screen verifying:
/// - Engrew Deep Teal (`#0C4A60`) & Golden Olive (`#8EA53D`) 2027 design tokens
/// - Live iOS Liquid Glass / Android Material 3 Expressive surface adaptation
/// - Instant trilingual (`en`, `he`, `ar`) LTR/RTL mirroring & typography clamp
/// - Live `Asia/Jerusalem` (IST/IDT) clock vs local device time
/// - Live network connectivity monitor
class FoundationHomeScreen extends ConsumerStatefulWidget {
  const FoundationHomeScreen({super.key});

  @override
  ConsumerState<FoundationHomeScreen> createState() =>
      _FoundationHomeScreenState();
}

class _FoundationHomeScreenState extends ConsumerState<FoundationHomeScreen> {
  late Timer _clockTimer;
  DateTime _nowUtc = DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() => _nowUtc = DateTime.now().toUtc());
      }
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeLocale = ref.watch(localeProvider);
    final activeThemeMode = ref.watch(themeModeProvider);
    final isOnline = ref
        .watch(connectivityProvider)
        .maybeWhen(data: (v) => v, orElse: () => true);

    final israelTimeStr =
        '${IsraelTime.format12h(_nowUtc)} ${IsraelTime.abbreviation(_nowUtc)}';
    final israelDateStr = IsraelTime.formatDateShort(
      _nowUtc,
      locale: activeLocale.languageCode,
    );
    final differs = IsraelTime.differsFromDeviceTime(_nowUtc);

    return Scaffold(
      body: Stack(
        children: [
          // Subtle ambient Mediterranean Teal & Olive glow at top
          Positioned(
            top: -100,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      EngrewColors.teal500.withValues(
                        alpha: isDark ? 0.25 : 0.14,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 80,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      EngrewColors.olive500.withValues(
                        alpha: isDark ? 0.18 : 0.11,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.lg,
                    EngrewSpacing.lg,
                    EngrewSpacing.xxxl,
                  ),
                  sliver: SliverList.list(
                    children: [
                      // Brand Header Row
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/engrew_logo.png',
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: EngrewSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.appTitle,
                                  style: theme.textTheme.titleLarge,
                                ),
                                Text(
                                  l10n.appSubtitle,
                                  style: theme.textTheme.labelSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          _StatusPill(
                            label: isOnline
                                ? l10n.onlineStatus
                                : l10n.offlineStatus,
                            color: isOnline
                                ? (isDark
                                      ? EngrewColors.liveDark
                                      : EngrewColors.liveLight)
                                : (isDark
                                      ? EngrewColors.warningDark
                                      : EngrewColors.warningLight),
                          ),
                        ],
                      ),
                      const SizedBox(height: EngrewSpacing.xl),

                      // Hero Card (Teal → Midnight)
                      Container(
                        padding: const EdgeInsets.all(EngrewSpacing.xl),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(EngrewRadii.xl),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              EngrewColors.teal800,
                              EngrewColors.teal950,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: EngrewColors.teal950.withValues(
                                alpha: isDark ? 0.5 : 0.22,
                              ),
                              blurRadius: 24,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: EngrewSpacing.md,
                                vertical: EngrewSpacing.xs + 2,
                              ),
                              decoration: BoxDecoration(
                                color: EngrewColors.olive500.withValues(
                                  alpha: 0.24,
                                ),
                                borderRadius: BorderRadius.circular(
                                  EngrewRadii.pill,
                                ),
                                border: Border.all(
                                  color: EngrewColors.olive400.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              child: Text(
                                l10n.phaseOneBadge,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: EngrewColors.olive200,
                                ),
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.lg),
                            Text(
                              l10n.welcomeHeading,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.sm),
                            Text(
                              l10n.welcomeBody,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: EngrewColors.teal100,
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.lg),
                            // Canonical Israel Time Chip
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: EngrewSpacing.md,
                                vertical: EngrewSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(
                                  EngrewRadii.md,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.schedule_rounded,
                                    color: EngrewColors.olive300,
                                    size: 18,
                                  ),
                                  const SizedBox(width: EngrewSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      '${l10n.israelTimeLabel}: $israelTimeStr · $israelDateStr'
                                      '${differs ? '\n${l10n.yourLocalTimeLabel}: ${IsraelTime.formatLocal12h(_nowUtc)}' : ''}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.lg),
                            Wrap(
                              spacing: EngrewSpacing.sm,
                              runSpacing: EngrewSpacing.sm,
                              children: [
                                EngrewButton(
                                  label: l10n.signIn,
                                  icon: Icons.login_rounded,
                                  variant: EngrewButtonVariant.accent,
                                  onPressed: () => context.go(AppRoutes.login),
                                ),
                                EngrewButton(
                                  label: 'Placement Test',
                                  icon: Icons.quiz_outlined,
                                  variant: EngrewButtonVariant.tonal,
                                  onPressed: () =>
                                      context.push(AppRoutes.placementTest),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.lg),

                      // Interactive Locale & Appearance Adaptive Surface
                      LiquidGlassSurface(
                        borderRadius: EngrewRadii.lg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.languageLabel,
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: EngrewSpacing.sm),
                            Wrap(
                              spacing: EngrewSpacing.sm,
                              runSpacing: EngrewSpacing.sm,
                              children: [
                                _ChoiceChip(
                                  label: 'English',
                                  selected: activeLocale.languageCode == 'en',
                                  onTap: () => ref
                                      .read(localeProvider.notifier)
                                      .setLocaleCode('en'),
                                ),
                                _ChoiceChip(
                                  label: 'עברית',
                                  selected: activeLocale.languageCode == 'he',
                                  onTap: () => ref
                                      .read(localeProvider.notifier)
                                      .setLocaleCode('he'),
                                ),
                                _ChoiceChip(
                                  label: 'العربية',
                                  selected: activeLocale.languageCode == 'ar',
                                  onTap: () => ref
                                      .read(localeProvider.notifier)
                                      .setLocaleCode('ar'),
                                ),
                              ],
                            ),
                            const SizedBox(height: EngrewSpacing.lg),
                            Text(
                              l10n.themeLabel,
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: EngrewSpacing.sm),
                            Wrap(
                              spacing: EngrewSpacing.sm,
                              runSpacing: EngrewSpacing.sm,
                              children: [
                                _ChoiceChip(
                                  label: l10n.themeSystem,
                                  selected: activeThemeMode == ThemeMode.system,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .setThemeMode(ThemeMode.system),
                                ),
                                _ChoiceChip(
                                  label: l10n.themeLight,
                                  selected: activeThemeMode == ThemeMode.light,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .setThemeMode(ThemeMode.light),
                                ),
                                _ChoiceChip(
                                  label: l10n.themeDark,
                                  selected: activeThemeMode == ThemeMode.dark,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .setThemeMode(ThemeMode.dark),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.xl),

                      // Phase 1 Core Architecture Status Grid
                      Text(
                        l10n.foundationCardsTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                      _CoreSystemCard(
                        icon: Icons.wifi_tethering_rounded,
                        title: l10n.coreNetworking,
                        subtitle: l10n.coreNetworkingDesc,
                        accent: EngrewColors.teal500,
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                      _CoreSystemCard(
                        icon: Icons.shield_outlined,
                        title: l10n.coreStorage,
                        subtitle: l10n.coreStorageDesc,
                        accent: EngrewColors.olive500,
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                      _CoreSystemCard(
                        icon: Icons.public_rounded,
                        title: l10n.coreTimezone,
                        subtitle: l10n.coreTimezoneDesc,
                        accent: EngrewColors.teal600,
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                      _CoreSystemCard(
                        icon: Icons.auto_awesome_rounded,
                        title: l10n.coreDesignSystem,
                        subtitle: l10n.coreDesignSystemDesc,
                        accent: EngrewColors.rarityEpic,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(EngrewRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: theme.colorScheme.primaryContainer,
      side: BorderSide(
        color: selected ? theme.colorScheme.primary : theme.colorScheme.outline,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EngrewRadii.pill),
      ),
    );
  }
}

class _CoreSystemCard extends StatelessWidget {
  const _CoreSystemCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(EngrewRadii.md),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: EngrewSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(subtitle, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(width: EngrewSpacing.sm),
            Icon(
              Icons.check_circle_rounded,
              color: theme.brightness == Brightness.dark
                  ? EngrewColors.liveDark
                  : EngrewColors.liveLight,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
