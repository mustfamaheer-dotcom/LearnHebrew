import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../auth/presentation/screens/profile_settings_screen.dart';
import '../../data/admin_command_repository.dart';

/// Full-parity **Liquid Glass** Admin System & Enterprise Command Hub (`System` tab).
///
/// Includes:
/// - **Broadcast Notification** (`POST /notifications/broadcast`)
/// - **Trigger Lesson Reminders** (`POST /notifications/reminders/trigger-check`)
/// - **System Audit Logs** (`GET /system-logs`)
/// - **Enterprise Config** (Levels, Languages, Session Types, Point Rules, Roles Matrix)
/// - **My Profile & Account Settings** (Theme, Language, Change Password, Sign Out)
class AdminSystemScreen extends ConsumerWidget {
  const AdminSystemScreen({super.key});

  void _openBroadcastSheet(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String targetRole = 'ALL';
    bool sending = false;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final bottomPad =
              MediaQuery.viewInsetsOf(ctx).bottom +
              MediaQuery.viewPaddingOf(ctx).bottom;
          return SafeArea(
            top: false,
            child: Container(
              margin: const EdgeInsets.fromLTRB(
                EngrewSpacing.md,
                0,
                EngrewSpacing.md,
                EngrewSpacing.md,
              ),
              padding: EdgeInsets.fromLTRB(
                EngrewSpacing.xl,
                EngrewSpacing.md,
                EngrewSpacing.xl,
                EngrewSpacing.xl + bottomPad,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF061A22) : Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.16)
                      : EngrewColors.teal900.withValues(alpha: 0.12),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.16),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: isDark
                              ? Colors.white24
                              : EngrewColors.slate200,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            color: EngrewColors.goldAccent(
                              Theme.of(ctx).brightness,
                            ).withValues(alpha: 0.16),
                          ),
                          child: Icon(
                            Icons.campaign_rounded,
                            color: EngrewColors.goldText(
                              Theme.of(ctx).brightness,
                            ),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Broadcast Announcement',
                                style: Theme.of(ctx).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'Send a real-time alert to selected audience',
                                style: Theme.of(ctx).textTheme.labelSmall
                                    ?.copyWith(
                                      color: EngrewColors.mutedText(
                                        Theme.of(ctx).brightness,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.lg),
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
                                onTap: () =>
                                    setModalState(() => targetRole = r.$1),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 9,
                                  ),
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
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(e.message)));
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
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
                  subtitle: 'Live platform activity, errors & security events',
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
                      'Levels, Languages, Session Types, Point Rules & Roles',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const _AdminEnterpriseConfigScreen(),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(adminSystemLogsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('System Audit Logs'),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                SizedBox(
                  height: 40,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.lg,
                    ),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final lvl in const ['ALL', 'INFO', 'WARN', 'ERROR'])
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
                    onRefresh: () async =>
                        ref.invalidate(adminSystemLogsProvider),
                    child: async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text(e.toString())),
                      data: (all) {
                        final logs = _level == 'ALL'
                            ? all
                            : all
                                  .where((l) => l.level == _level)
                                  .toList(growable: false);
                        if (logs.isEmpty) {
                          return const Center(child: Text('No system logs.'));
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(EngrewSpacing.lg),
                          itemCount: logs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (_, i) {
                            final log = logs[i];
                            final color = switch (log.level) {
                              'ERROR' => const Color(0xFFEF4444),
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

class _AdminEnterpriseConfigScreen extends ConsumerWidget {
  const _AdminEnterpriseConfigScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(adminCommandRepositoryProvider);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Enterprise Config'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Levels'),
              Tab(text: 'Languages'),
              Tab(text: 'Sessions'),
              Tab(text: 'Point Rules'),
              Tab(text: 'Roles'),
            ],
          ),
        ),
        body: SizedBox.expand(
          child: EngrewAmbientBackdrop(
            child: SafeArea(
              bottom: false,
              child: TabBarView(
                children: [
                  _ConfigList(
                    future: repo.fetchListEndpoint(ApiEndpoints.levels),
                  ),
                  _ConfigList(
                    future: repo.fetchListEndpoint(ApiEndpoints.languages),
                  ),
                  _ConfigList(
                    future: repo.fetchListEndpoint(ApiEndpoints.sessionTypes),
                  ),
                  _ConfigList(
                    future: repo.fetchListEndpoint(ApiEndpoints.pointRules),
                  ),
                  _ConfigList(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.rolesMatrix,
                      wrapKey: 'roles',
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

class _ConfigList extends StatelessWidget {
  const _ConfigList({required this.future});

  final Future<List<Map<String, dynamic>>> future;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return Center(child: Text(snap.error.toString()));
        final items = snap.data ?? const [];
        if (items.isEmpty)
          return const Center(child: Text('No entries found.'));
        return ListView.separated(
          padding: const EdgeInsets.all(EngrewSpacing.lg),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: EngrewSpacing.sm),
          itemBuilder: (_, i) {
            final m = items[i];
            final title =
                (m['labelEn'] ??
                        m['nameEn'] ??
                        m['name'] ??
                        m['code'] ??
                        m['action'] ??
                        'Item')
                    .toString();
            final sub = [
              if (m['code'] != null) 'Code: ${m['code']}',
              if (m['durationMinutes'] != null) '${m['durationMinutes']} min',
              if (m['points'] != null) '+${m['points']} XP',
              if (m['coins'] != null) '+${m['coins']} Coins',
            ].join(' · ');
            return LiquidGlassSurface(
              forceGlass: true,
              borderRadius: 18,
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: sub.isNotEmpty ? Text(sub) : null,
              ),
            );
          },
        );
      },
    );
  }
}
