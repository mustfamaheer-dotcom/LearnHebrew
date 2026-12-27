import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../family/presentation/widgets/family_profile_switcher_pill.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

/// Modern **Liquid Glass** Student Home Dashboard (`S11`).
class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final dashboardAsync = ref.watch(studentDashboardProvider);
    final localeCode = ref.watch(localeProvider).languageCode;

    if (authState is! AuthAuthenticated) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = authState.user;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          l10n.helloName(user.firstName),
          style: theme.textTheme.titleLarge,
        ),
        actions: [
          const FamilyProfileSwitcherPill(),
          const NotificationBellButton(),
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: l10n.walletTitle,
            onPressed: () => context.push(AppRoutes.studentWallet),
          ),
          const SizedBox(width: EngrewSpacing.xs),
        ],
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(studentDashboardProvider);
              await ref.read(studentDashboardProvider.future);
            },
            child: dashboardAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ListView(
                padding: const EdgeInsets.all(EngrewSpacing.xl),
                children: [
                  Text(err.toString(), style: theme.textTheme.bodyMedium),
                  const SizedBox(height: EngrewSpacing.md),
                  EngrewButton(
                    label: l10n.retry,
                    onPressed: () => ref.invalidate(studentDashboardProvider),
                  ),
                ],
              ),
              data: (dashboard) => ListView(
                padding: const EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  EngrewSpacing.sm,
                  EngrewSpacing.lg,
                  128,
                ),
                children: [
                  if (dashboard.fromCache)
                    Padding(
                      padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                      child: Chip(
                        avatar: const Icon(
                          Icons.offline_bolt_outlined,
                          size: 16,
                        ),
                        label: Text(l10n.offlineStatus),
                      ),
                    ),

                  // Liquid Glass Bento Metric Tiles
                  Row(
                    children: [
                      Expanded(
                        child: _GlassMetricTile(
                          label: l10n.xpLabel,
                          value: '${dashboard.totalPoints}',
                          icon: Icons.bolt_rounded,
                          color: EngrewColors.teal400,
                        ),
                      ),
                      const SizedBox(width: EngrewSpacing.sm),
                      Expanded(
                        child: _GlassMetricTile(
                          label: l10n.coinsLabel,
                          value: '${dashboard.coins}',
                          icon: Icons.monetization_on_rounded,
                          color: const Color(0xFFF6DE96),
                        ),
                      ),
                      const SizedBox(width: EngrewSpacing.sm),
                      Expanded(
                        child: _GlassMetricTile(
                          label: l10n.streakLabel,
                          value: '${dashboard.streakDays}d',
                          icon: Icons.local_fire_department_rounded,
                          color: EngrewColors.olive400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.lg),

                  // Hero Live Lesson Countdown Island
                  _LiveLessonCountdownIsland(
                    lesson: dashboard.nextLesson,
                    onBookTap: () => context.push(AppRoutes.studentBook),
                  ),
                  const SizedBox(height: EngrewSpacing.lg),

                  // Quick Access Hub (all website student modules 1 tap away)
                  SizedBox(
                    height: 84,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _QuickHubChip(
                          icon: Icons.insights_rounded,
                          label: 'Progress',
                          color: EngrewColors.teal400,
                          onTap: () => context.push(AppRoutes.studentProgress),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        _QuickHubChip(
                          icon: Icons.video_library_rounded,
                          label: 'Recordings',
                          color: EngrewColors.olive400,
                          onTap: () =>
                              context.push(AppRoutes.studentRecordings),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        _QuickHubChip(
                          icon: Icons.quiz_rounded,
                          label: 'Exams',
                          color: const Color(0xFFF6DE96),
                          onTap: () => context.push(AppRoutes.studentExams),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        _QuickHubChip(
                          icon: Icons.workspace_premium_rounded,
                          label: 'Certificates',
                          color: const Color(0xFFD4AF37),
                          onTap: () =>
                              context.push(AppRoutes.studentCertificates),
                        ),
                        const SizedBox(width: EngrewSpacing.sm),
                        _QuickHubChip(
                          icon: Icons.storefront_rounded,
                          label: 'Store',
                          color: EngrewColors.teal300,
                          onTap: () => context.push(AppRoutes.studentStore),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: EngrewSpacing.xl),

                  // Session Credits
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.sessionBalancesTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      TextButton(
                        onPressed: () => context.push(AppRoutes.studentWallet),
                        child: Text(
                          l10n.walletTitle,
                          style: TextStyle(
                            color: EngrewColors.goldText(theme.brightness),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.xs),
                  LiquidGlassSurface(
                    forceGlass: true,
                    borderRadius: EngrewRadii.lg,
                    padding: const EdgeInsets.all(EngrewSpacing.lg),
                    child: dashboard.sessionBalances.isEmpty
                        ? Row(
                            children: [
                              const Icon(
                                Icons.confirmation_number_outlined,
                                color: EngrewColors.teal400,
                                size: 20,
                              ),
                              const SizedBox(width: EngrewSpacing.sm),
                              Text(
                                l10n.creditsLeft(0),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          )
                        : Wrap(
                            spacing: EngrewSpacing.sm,
                            runSpacing: EngrewSpacing.sm,
                            children: [
                              for (final b in dashboard.sessionBalances)
                                _QuotaBadge(
                                  label: b.labelForLocale(localeCode),
                                  credits: b.balance,
                                  creditsLabel: l10n.creditsLeft(b.balance),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: EngrewSpacing.xl),

                  // Pending Homework
                  Text(
                    l10n.pendingHomeworkTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: EngrewSpacing.sm),
                  if (dashboard.pendingHomework.isEmpty)
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: EngrewRadii.lg,
                      padding: const EdgeInsets.all(EngrewSpacing.lg),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: EngrewColors.liveDark,
                          ),
                          const SizedBox(width: EngrewSpacing.sm),
                          Expanded(
                            child: Text(
                              l10n.noPendingHomework,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final hw in dashboard.pendingHomework.take(3))
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EngrewSpacing.sm,
                        ),
                        child: LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: EngrewRadii.lg,
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            leading: const Icon(
                              Icons.assignment_outlined,
                              color: EngrewColors.teal400,
                            ),
                            title: Text(
                              hw.title,
                              style: theme.textTheme.titleMedium,
                            ),
                            subtitle: Text(
                              hw.status,
                              style: theme.textTheme.labelSmall,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () =>
                                context.push(AppRoutes.homeworkSolve(hw.id)),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveLessonCountdownIsland extends ConsumerStatefulWidget {
  const _LiveLessonCountdownIsland({
    required this.lesson,
    required this.onBookTap,
  });

  final LessonSummary? lesson;
  final VoidCallback onBookTap;

  @override
  ConsumerState<_LiveLessonCountdownIsland> createState() =>
      _LiveLessonCountdownIslandState();
}

class _LiveLessonCountdownIslandState
    extends ConsumerState<_LiveLessonCountdownIsland> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _updateRemaining();
    });
  }

  @override
  void didUpdateWidget(covariant _LiveLessonCountdownIsland oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lesson?.id != widget.lesson?.id) {
      _updateRemaining();
    }
  }

  void _updateRemaining() {
    final lesson = widget.lesson;
    if (lesson == null) return;
    final diff = lesson.scheduledAt.difference(DateTime.now().toUtc());
    final next = diff.isNegative ? Duration.zero : diff;
    // Skip redundant setState ticks when >24h away (display only shows days + hours)
    if (next.inHours >= 24 &&
        _remaining.inHours >= 24 &&
        next.inHours == _remaining.inHours) {
      return;
    }
    setState(() => _remaining = next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatCountdown(Duration d) {
    if (d.inHours >= 24) {
      return '${d.inDays}d ${d.inHours.remainder(24)}h';
    }
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final lesson = widget.lesson;

    return Container(
      padding: const EdgeInsets.all(EngrewSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E5A73), Color(0xFF062C3A), Color(0xFF031922)],
        ),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF04222D).withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: lesson == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.nextLessonTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: const Color(0xFFF6DE96),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.noUpcomingLesson,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: EngrewSpacing.lg),
                EngrewButton(
                  label: l10n.bookLesson,
                  icon: Icons.add_rounded,
                  variant: EngrewButtonVariant.accent,
                  onPressed: widget.onBookTap,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    EngrewAdaptiveImage(
                      src: lesson.teacherAvatarUrl,
                      size: 46,
                      apiOrigin: apiOrigin,
                      fallbackName: lesson.teacherName,
                    ),
                    const SizedBox(width: EngrewSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.nextLessonTitle,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: const Color(0xFFF6DE96),
                            ),
                          ),
                          Text(
                            lesson.teacherName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text('${lesson.durationMinutes}m'),
                      side: BorderSide.none,
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                      labelStyle: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: EngrewSpacing.md),
                Text(
                  '${IsraelTime.formatDateShort(lesson.scheduledAt)} · '
                  '${IsraelTime.format12h(lesson.scheduledAt)} '
                  '${IsraelTime.abbreviation(lesson.scheduledAt)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: EngrewColors.teal100,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.startsIn(_formatCountdown(_remaining)),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: EngrewSpacing.lg),
                Wrap(
                  spacing: EngrewSpacing.sm,
                  runSpacing: EngrewSpacing.sm,
                  children: [
                    EngrewButton(
                      label: l10n.joinZoomClass,
                      icon: Icons.videocam_rounded,
                      variant: EngrewButtonVariant.accent,
                      onPressed: () async {
                        final zoom = lesson.zoomLink;
                        final uri = zoom != null && zoom.isNotEmpty
                            ? Uri.tryParse(zoom)
                            : null;
                        if (uri != null &&
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            )) {
                          return;
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Zoom link pending from teacher.'),
                            ),
                          );
                        }
                      },
                    ),
                    EngrewButton(
                      label: l10n.bookLesson,
                      icon: Icons.add_rounded,
                      variant: EngrewButtonVariant.tonal,
                      onPressed: widget.onBookTap,
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _GlassMetricTile extends StatelessWidget {
  const _GlassMetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(
        horizontal: EngrewSpacing.sm,
        vertical: EngrewSpacing.md,
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.titleMedium),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _QuotaBadge extends StatelessWidget {
  const _QuotaBadge({
    required this.label,
    required this.credits,
    required this.creditsLabel,
  });

  final String label;
  final int credits;
  final String creditsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = credits > 0;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: EngrewSpacing.md,
        vertical: EngrewSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: active
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.72)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(EngrewRadii.md),
        border: Border.all(
          color: active
              ? const Color(0xFFD4AF37).withValues(alpha: 0.5)
              : theme.colorScheme.outline.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          Text(creditsLabel, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _QuickHubChip extends StatelessWidget {
  const _QuickHubChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 92,
        child: LiquidGlassSurface(
          forceGlass: true,
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
