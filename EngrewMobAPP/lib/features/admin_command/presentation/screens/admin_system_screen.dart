import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../auth/presentation/screens/profile_settings_screen.dart';
import '../../data/admin_command_repository.dart';
import '../widgets/admin_glass_sheet.dart';
import 'admin_enterprise_config_screen.dart';
import 'admin_platform_cms_screen.dart';

/// Full-parity **Liquid Glass** Admin System & Enterprise Command Hub (`System` tab).
///
/// Includes:
/// - **Broadcast Notification** (`POST /notifications/broadcast`)
/// - **Trigger Lesson Reminders** (`POST /notifications/reminders/trigger-check`)
/// - **System Audit Logs** (`GET /system-logs`, stats, DB maintenance, purge)
/// - **Enterprise Configuration** (Full CRUD for Levels, Languages, Session Types, Point Rules & Roles)
/// - **Platform Settings & Legal CMS** (Currency, Session Pricing, Landing CMS, Legal Pages, Teacher Videos)
/// - **My Profile & Account Settings** (Theme, Language, Change Password, Sign Out)
class AdminSystemScreen extends ConsumerWidget {
  const AdminSystemScreen({super.key});

  void _openBroadcastSheet(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String targetRole = 'ALL';
    bool sending = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Broadcast Announcement',
      subtitle: 'Send a real-time alert to selected audience',
      icon: Icons.campaign_rounded,
      accentColor: EngrewColors.goldAccent(Theme.of(context).brightness),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(EngrewRadii.pill),
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : EngrewColors.slate100,
                ),
                child: Row(
                  children: [
                    for (final r in const [
                      ('ALL', 'All Users'),
                      ('STUDENT', 'Students'),
                      ('TEACHER', 'Teachers'),
                    ])
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setModalState(() => targetRole = r.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                EngrewRadii.pill,
                              ),
                              color: targetRole == r.$1
                                  ? (isDark
                                        ? EngrewColors.olive500
                                        : EngrewColors.teal800)
                                  : Colors.transparent,
                            ),
                            child: Text(
                              r.$2,
                              textAlign: TextAlign.center,
                              style: Theme.of(ctx).textTheme.labelMedium
                                  ?.copyWith(
                                    fontWeight: targetRole == r.$1
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: targetRole == r.$1
                                        ? Colors.white
                                        : null,
                                  ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),
              TextField(
                controller: titleCtrl,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                decoration: const InputDecoration(
                  labelText: 'Announcement Title',
                  prefixIcon: Icon(Icons.title_rounded, size: 18),
                ),
              ),
              const SizedBox(height: EngrewSpacing.sm),
              TextField(
                controller: bodyCtrl,
                maxLines: 3,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                decoration: const InputDecoration(
                  labelText: 'Message Body',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: EngrewSpacing.lg),
              EngrewButton(
                label: 'Send Broadcast',
                icon: Icons.send_rounded,
                variant: EngrewButtonVariant.accent,
                isLoading: sending,
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty ||
                      bodyCtrl.text.trim().isEmpty) {
                    return;
                  }
                  setModalState(() => sending = true);
                  try {
                    await ref
                        .read(adminCommandRepositoryProvider)
                        .broadcastNotification(
                          titleEn: titleCtrl.text,
                          bodyEn: bodyCtrl.text,
                          targetRole: targetRole,
                        );
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Broadcast notification sent!'),
                        ),
                      );
                    }
                  } on AppFailure catch (e) {
                    setModalState(() => sending = false);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(e.message)));
                    }
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('System & Enterprise'),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                EngrewSpacing.lg,
                EngrewSpacing.sm,
                EngrewSpacing.lg,
                132,
              ),
              children: [
                _SystemTile(
                  icon: Icons.campaign_rounded,
                  color: EngrewColors.goldAccent(theme.brightness),
                  title: 'Broadcast Announcement',
                  subtitle: 'Send real-time notifications to students or staff',
                  onTap: () => _openBroadcastSheet(context, ref),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                _SystemTile(
                  icon: Icons.alarm_on_rounded,
                  color: EngrewColors.teal400,
                  title: 'Trigger Lesson Reminders',
                  subtitle: 'Run upcoming live-class reminder check now',
                  onTap: () async {
                    HapticFeedback.mediumImpact();
                    try {
                      await ref
                          .read(adminCommandRepositoryProvider)
                          .triggerLessonReminders();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Lesson reminder check triggered!'),
                          ),
                        );
                      }
                    } on AppFailure catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message)));
                      }
                    }
                  },
                ),
                const SizedBox(height: EngrewSpacing.sm),
                _SystemTile(
                  icon: Icons.terminal_rounded,
                  color: const Color(0xFF0EA5E9),
                  title: 'System Audit Logs',
                  subtitle: 'Live telemetry, search, DB maintenance & purge',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const _AdminSystemLogsScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                _SystemTile(
                  icon: Icons.settings_applications_rounded,
                  color: EngrewColors.olive500,
                  title: 'Enterprise Configuration',
                  subtitle:
                      'CRUD for Levels, Languages, Sessions, Points & Roles',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdminEnterpriseConfigScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                _SystemTile(
                  icon: Icons.gavel_rounded,
                  color: const Color(0xFFEC4899),
                  title: 'Platform Settings & Legal CMS',
                  subtitle:
                      'Currency, pricing, landing CMS, legal pages & videos',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdminPlatformCmsScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                _SystemTile(
                  icon: Icons.manage_accounts_rounded,
                  color: const Color(0xFFA855F7),
                  title: 'Profile, Theme & Sign Out',
                  subtitle:
                      'Light/Dark appearance, language, password & sign out',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ProfileSettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SystemTile extends StatelessWidget {
  const _SystemTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 22,
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: EngrewSpacing.md,
          vertical: 8,
        ),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: color.withValues(alpha: 0.16),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.labelSmall?.copyWith(
            color: EngrewColors.mutedText(theme.brightness),
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _AdminSystemLogsScreen extends ConsumerStatefulWidget {
  const _AdminSystemLogsScreen();

  @override
  ConsumerState<_AdminSystemLogsScreen> createState() =>
      _AdminSystemLogsScreenState();
}

class _AdminSystemLogsScreenState
    extends ConsumerState<_AdminSystemLogsScreen> {
  String _level = 'ALL';
  String _search = '';

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(adminSystemLogsProvider);
    final statsAsync = ref.watch(adminSystemLogsStatsProvider);
    final repo = ref.watch(adminCommandRepositoryProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('System Audit Logs'),
        actions: [
          IconButton(
            tooltip: 'Run DB Maintenance',
            icon: const Icon(Icons.cleaning_services_rounded),
            onPressed: () async {
              final ok = await showEngrewGlassConfirmDialog(
                context: context,
                title: 'Run DB Maintenance?',
                message:
                    'Prune stale INFO logs and expired refresh tokens now?',
                confirmLabel: 'Run',
                cancelLabel: 'Cancel',
                icon: Icons.cleaning_services_rounded,
              );
              if (ok != true) return;
              try {
                final res = await repo.runSystemMaintenance();
                ref.invalidate(adminSystemLogsProvider);
                ref.invalidate(adminSystemLogsStatsProvider);
                _showSnack(
                  'Pruned ${res['deletedSystemLogs'] ?? 0} logs & ${res['deletedRefreshTokens'] ?? 0} tokens.',
                );
              } on AppFailure catch (e) {
                _showSnack(e.message);
              }
            },
          ),
          IconButton(
            tooltip: 'Purge >30d Logs',
            icon: const Icon(
              Icons.delete_sweep_rounded,
              color: Color(0xFFEF4444),
            ),
            onPressed: () async {
              final ok = await showEngrewGlassConfirmDialog(
                context: context,
                title: 'Purge Old Logs?',
                message: 'Delete audit logs older than 30 days?',
                confirmLabel: 'Purge',
                cancelLabel: 'Cancel',
                icon: Icons.delete_sweep_rounded,
                isDestructive: true,
              );
              if (ok != true) return;
              try {
                final res = await repo.purgeSystemLogs(days: 30);
                ref.invalidate(adminSystemLogsProvider);
                ref.invalidate(adminSystemLogsStatsProvider);
                _showSnack('${res['message'] ?? 'Old logs purged.'}');
              } on AppFailure catch (e) {
                _showSnack(e.message);
              }
            },
          ),
        ],
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                statsAsync.maybeWhen(
                  data: (data) {
                    final kpis = data['kpis'] is Map<String, dynamic>
                        ? data['kpis'] as Map<String, dynamic>
                        : const <String, dynamic>{};
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.xs,
                        EngrewSpacing.lg,
                        EngrewSpacing.xs,
                      ),
                      child: LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Text(
                              'Today: ${kpis['totalToday'] ?? 0}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Errors: ${kpis['errorRate'] ?? '0%'}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFEF4444),
                              ),
                            ),
                            Text(
                              '${kpis['avgResponseMs'] ?? 0}ms avg',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: EngrewColors.teal400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    0,
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    decoration: InputDecoration(
                      hintText: 'Filter by message, path, or email...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(EngrewRadii.pill),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.lg,
                    ),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final lvl in const [
                        'ALL',
                        'INFO',
                        'WARN',
                        'ERROR',
                        'CRITICAL',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(lvl),
                            selected: _level == lvl,
                            onSelected: (_) => setState(() => _level = lvl),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(adminSystemLogsProvider);
                      ref.invalidate(adminSystemLogsStatsProvider);
                    },
                    child: async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text(e.toString())),
                      data: (all) {
                        final logs = all
                            .where((l) {
                              if (_level != 'ALL' && l.level != _level) {
                                return false;
                              }
                              if (_search.trim().isNotEmpty) {
                                final q = _search.toLowerCase();
                                return l.message.toLowerCase().contains(q) ||
                                    l.action.toLowerCase().contains(q) ||
                                    (l.path ?? '').toLowerCase().contains(q) ||
                                    (l.actorEmail ?? '').toLowerCase().contains(
                                      q,
                                    );
                              }
                              return true;
                            })
                            .toList(growable: false);
                        if (logs.isEmpty) {
                          return const Center(child: Text('No system logs.'));
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.sm,
                            EngrewSpacing.lg,
                            132,
                          ),
                          itemCount: logs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (_, i) {
                            final log = logs[i];
                            final color = switch (log.level) {
                              'ERROR' || 'CRITICAL' => const Color(0xFFEF4444),
                              'WARN' => const Color(0xFFF59E0B),
                              _ => EngrewColors.teal400,
                            };
                            return LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 18,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          color: color.withValues(alpha: 0.16),
                                        ),
                                        child: Text(
                                          log.level,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          log.action,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                      Text(
                                        IsraelTime.format12h(log.createdAt),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                  if (log.message.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      log.message,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                  if (log.path != null ||
                                      log.actorEmail != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        if (log.method != null &&
                                            log.path != null)
                                          '${log.method} ${log.path}',
                                        if (log.statusCode != null)
                                          'HTTP ${log.statusCode}',
                                        if (log.actorEmail != null)
                                          log.actorEmail!,
                                      ].join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: EngrewColors.mutedText(
                                              theme.brightness,
                                            ),
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
