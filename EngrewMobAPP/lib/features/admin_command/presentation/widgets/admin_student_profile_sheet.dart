import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/providers/cache_for_extension.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../data/admin_command_repository.dart';

final class AdminStudentProfileData {
  const AdminStudentProfileData({
    required this.remainingTotal,
    required this.sessionBalances,
    required this.packages,
    required this.upcomingLessons,
    required this.pastLessons,
    required this.completedCount,
    required this.cancelledCount,
    required this.levelCode,
  });

  final int remainingTotal;
  final List<Map<String, dynamic>> sessionBalances;
  final List<Map<String, dynamic>> packages;
  final List<Map<String, dynamic>> upcomingLessons;
  final List<Map<String, dynamic>> pastLessons;
  final int completedCount;
  final int cancelledCount;
  final String levelCode;
}

final adminStudentProfileProvider = FutureProvider.autoDispose
    .family<AdminStudentProfileData, String>((ref, studentOrUserId) async {
      ref.cacheFor(const Duration(seconds: 45));
      final dio = ref.watch(dioProvider);

      final results = await Future.wait<Response<dynamic>>([
        dio.get<dynamic>(ApiEndpoints.studentDashboard(studentOrUserId)),
        dio.get<dynamic>(ApiEndpoints.studentLessons(studentOrUserId)),
        dio
            .get<dynamic>(ApiEndpoints.studentPackages(studentOrUserId))
            .catchError(
              (_) => Response<dynamic>(
                requestOptions: RequestOptions(
                  path: ApiEndpoints.studentPackages(studentOrUserId),
                ),
                data: const <String, dynamic>{'packages': <dynamic>[]},
              ),
            ),
      ]);

      final dash = results[0].data is Map<String, dynamic>
          ? results[0].data as Map<String, dynamic>
          : const <String, dynamic>{};

      final rawLessonsData = results[1].data;
      final rawLessons = rawLessonsData is List
          ? rawLessonsData
          : (rawLessonsData is Map<String, dynamic>
                ? rawLessonsData['lessons']
                : null);
      final allLessons = rawLessons is List
          ? rawLessons.whereType<Map<String, dynamic>>().toList(growable: false)
          : const <Map<String, dynamic>>[];

      final rawPkgsData = results[2].data;
      final rawPkgs = rawPkgsData is List
          ? rawPkgsData
          : (rawPkgsData is Map<String, dynamic>
                ? rawPkgsData['packages']
                : null);
      final packages = rawPkgs is List
          ? rawPkgs.whereType<Map<String, dynamic>>().toList(growable: false)
          : const <Map<String, dynamic>>[];

      final rawBalances = dash['sessionBalances'];
      final sessionBalances = rawBalances is List
          ? rawBalances.whereType<Map<String, dynamic>>().toList(
              growable: false,
            )
          : const <Map<String, dynamic>>[];

      final now = DateTime.now().toUtc();
      final upcoming = <Map<String, dynamic>>[];
      final past = <Map<String, dynamic>>[];
      int completed = 0;
      int cancelled = 0;

      for (final l in allLessons) {
        final status = '${l['status'] ?? ''}'.toUpperCase();
        if (status == 'COMPLETED') completed++;
        if (status == 'CANCELLED' || status == 'NO_SHOW') cancelled++;
        final dt = DateTime.tryParse('${l['scheduledAt'] ?? ''}')?.toUtc();
        if (status == 'SCHEDULED' &&
            dt != null &&
            dt.isAfter(now.subtract(const Duration(minutes: 15)))) {
          upcoming.add(l);
        } else {
          past.add(l);
        }
      }

      upcoming.sort((a, b) {
        final da = DateTime.tryParse('${a['scheduledAt'] ?? ''}') ?? now;
        final db = DateTime.tryParse('${b['scheduledAt'] ?? ''}') ?? now;
        return da.compareTo(db);
      });
      past.sort((a, b) {
        final da = DateTime.tryParse('${a['scheduledAt'] ?? ''}') ?? now;
        final db = DateTime.tryParse('${b['scheduledAt'] ?? ''}') ?? now;
        return db.compareTo(da);
      });

      int balanceSum = 0;
      for (final sb in sessionBalances) {
        final bal = sb['balance'];
        final n = bal is num ? bal.toInt() : int.tryParse('$bal') ?? 0;
        if (n > 0) balanceSum += n;
      }

      final activePkg = dash['activePackage'] is Map<String, dynamic>
          ? dash['activePackage'] as Map<String, dynamic>
          : null;
      final pkgTotal = activePkg?['lessonsTotal'] is num
          ? (activePkg!['lessonsTotal'] as num).toInt()
          : int.tryParse('${activePkg?['lessonsTotal']}') ?? 0;
      final pkgUsed = activePkg?['lessonsUsed'] is num
          ? (activePkg!['lessonsUsed'] as num).toInt()
          : int.tryParse('${activePkg?['lessonsUsed']}') ?? 0;
      final pkgRemaining = (pkgTotal - pkgUsed).clamp(0, 9999);

      final studentObj = dash['student'] is Map<String, dynamic>
          ? dash['student'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final levelModel = studentObj['levelModel'] is Map<String, dynamic>
          ? studentObj['levelModel'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final levelCode = (levelModel['code'] ?? studentObj['level'] ?? 'A1')
          .toString();

      return AdminStudentProfileData(
        remainingTotal: sessionBalances.isNotEmpty ? balanceSum : pkgRemaining,
        sessionBalances: sessionBalances,
        packages: packages,
        upcomingLessons: upcoming,
        pastLessons: past,
        completedCount: completed,
        cancelledCount: cancelled,
        levelCode: levelCode,
      );
    });

/// Opens a full **Liquid Glass** Student Profile & Lessons Overview sheet
/// showing remaining lessons, upcoming booked classes, past history, and quotas.
Future<void> showAdminStudentProfileSheet({
  required BuildContext context,
  required AdminUserItem user,
  required VoidCallback onOpenActions,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AdminStudentProfileSheet(
      user: user,
      onOpenActions: () {
        Navigator.of(ctx).pop();
        onOpenActions();
      },
    ),
  );
}

class _AdminStudentProfileSheet extends ConsumerStatefulWidget {
  const _AdminStudentProfileSheet({
    required this.user,
    required this.onOpenActions,
  });

  final AdminUserItem user;
  final VoidCallback onOpenActions;

  @override
  ConsumerState<_AdminStudentProfileSheet> createState() =>
      _AdminStudentProfileSheetState();
}

class _AdminStudentProfileSheetState
    extends ConsumerState<_AdminStudentProfileSheet> {
  int _tab = 0; // 0 = Upcoming, 1 = Past, 2 = Quotas & Packages

  String get _lookupId =>
      (widget.user.studentId != null && widget.user.studentId!.isNotEmpty)
      ? widget.user.studentId!
      : widget.user.id;

  Color _statusColor(String status) => switch (status.toUpperCase()) {
    'COMPLETED' => EngrewColors.liveLight,
    'CANCELLED' || 'NO_SHOW' => const Color(0xFFEF4444),
    _ => EngrewColors.teal500,
  };

  Widget _buildLessonCard(
    ThemeData theme,
    Map<String, dynamic> lesson, {
    required bool isUpcoming,
  }) {
    final dt = DateTime.tryParse('${lesson['scheduledAt'] ?? ''}');
    final dateStr = dt != null
        ? '${IsraelTime.formatDateShort(dt.toUtc())} · ${IsraelTime.format12h(dt.toUtc())}'
        : 'Scheduled';
    final teacher = lesson['teacher'] is Map<String, dynamic>
        ? lesson['teacher'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final tUser = teacher['user'] is Map<String, dynamic>
        ? teacher['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final teacherName = '${tUser['firstName'] ?? ''} ${tUser['lastName'] ?? ''}'
        .trim();
    final duration = lesson['durationMinutes'] ?? 25;
    final status = '${lesson['status'] ?? 'SCHEDULED'}'.toUpperCase();
    final statusClr = _statusColor(status);
    final zoomLink = lesson['zoomLink']?.toString();

    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 18,
      padding: const EdgeInsets.all(EngrewSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: statusClr.withValues(alpha: 0.14),
            ),
            child: Icon(
              isUpcoming
                  ? Icons.event_available_rounded
                  : Icons.history_rounded,
              color: statusClr,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$dateStr (IL)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${teacherName.isEmpty ? 'Assigned Teacher' : teacherName} · $duration min',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: EngrewColors.mutedText(theme.brightness),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(EngrewRadii.pill),
                  color: statusClr.withValues(alpha: 0.15),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: statusClr,
                  ),
                ),
              ),
              if (isUpcoming && zoomLink != null && zoomLink.isNotEmpty) ...[
                const SizedBox(height: 6),
                InkWell(
                  onTap: () {
                    final uri = Uri.tryParse(zoomLink);
                    if (uri != null) {
                      launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.videocam_rounded,
                        size: 14,
                        color: EngrewColors.teal500,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Zoom',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: EngrewColors.teal500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final profileAsync = ref.watch(adminStudentProfileProvider(_lookupId));
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0A1922) : const Color(0xFFF6FAFB),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : EngrewColors.teal900.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: theme.colorScheme.onSurface.withValues(alpha: 0.22),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              EngrewSpacing.sm,
            ),
            child: Row(
              children: [
                EngrewAdaptiveImage(
                  src: widget.user.avatarUrl,
                  size: 48,
                  apiOrigin: apiOrigin,
                  fallbackName: widget.user.firstName,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        [
                          widget.user.email,
                          if (widget.user.phone != null &&
                              widget.user.phone!.isNotEmpty)
                            widget.user.phone!,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: EngrewColors.mutedText(theme.brightness),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: widget.onOpenActions,
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('Actions'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: profileAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(EngrewSpacing.xl),
                child: Center(child: Text(err.toString())),
              ),
              data: (data) => ListView(
                padding: EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  EngrewSpacing.md,
                  EngrewSpacing.lg,
                  bottomInset + EngrewSpacing.xl,
                ),
                children: [
                  // 4 KPI Summary Grid
                  Row(
                    children: [
                      Expanded(
                        child: _KpiMiniTile(
                          label: 'Remaining',
                          value: '${data.remainingTotal}',
                          color: EngrewColors.liveLight,
                          icon: Icons.bolt_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _KpiMiniTile(
                          label: 'Upcoming',
                          value: '${data.upcomingLessons.length}',
                          color: EngrewColors.teal500,
                          icon: Icons.calendar_today_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _KpiMiniTile(
                          label: 'Completed',
                          value: '${data.completedCount}',
                          color: EngrewColors.olive500,
                          icon: Icons.check_circle_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _KpiMiniTile(
                          label: 'Cancelled',
                          value: '${data.cancelledCount}',
                          color: const Color(0xFFEF4444),
                          icon: Icons.cancel_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.md),

                  // 3 Segmented Filter Chips
                  Row(
                    children: [
                      for (final t in [
                        (0, 'Upcoming (${data.upcomingLessons.length})'),
                        (1, 'Past (${data.pastLessons.length})'),
                        (2, 'Quotas & Pkgs'),
                      ])
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: t.$1 < 2 ? 6 : 0),
                            child: ChoiceChip(
                              label: Center(
                                child: Text(
                                  t.$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              selected: _tab == t.$1,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _tab = t.$1);
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.md),

                  if (_tab == 0) ...[
                    if (data.upcomingLessons.isEmpty)
                      const _EmptySectionNote(
                        icon: Icons.event_busy_rounded,
                        text: 'No upcoming lessons booked.',
                      )
                    else
                      for (final l in data.upcomingLessons) ...[
                        _buildLessonCard(theme, l, isUpcoming: true),
                        const SizedBox(height: 8),
                      ],
                  ] else if (_tab == 1) ...[
                    if (data.pastLessons.isEmpty)
                      const _EmptySectionNote(
                        icon: Icons.history_toggle_off_rounded,
                        text: 'No previous lessons recorded yet.',
                      )
                    else
                      for (final l in data.pastLessons) ...[
                        _buildLessonCard(theme, l, isUpcoming: false),
                        const SizedBox(height: 8),
                      ],
                  ] else ...[
                    Text(
                      'Session Credits',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (data.sessionBalances.isEmpty)
                      const _EmptySectionNote(
                        icon: Icons.inventory_2_outlined,
                        text: 'No session credit balances assigned.',
                      )
                    else
                      for (final sb in data.sessionBalances) ...[
                        LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 16,
                          padding: const EdgeInsets.symmetric(
                            horizontal: EngrewSpacing.md,
                            vertical: EngrewSpacing.sm,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${(sb['sessionType'] is Map ? (sb['sessionType']['nameEn'] ?? sb['sessionType']['name']) : null) ?? 'Session'}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    EngrewRadii.pill,
                                  ),
                                  color: EngrewColors.liveLight.withValues(
                                    alpha: 0.16,
                                  ),
                                ),
                                child: Text(
                                  '${sb['balance'] ?? 0} left',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: EngrewColors.liveLight,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    const SizedBox(height: EngrewSpacing.sm),
                    Text(
                      'Packages (${data.packages.length})',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (data.packages.isEmpty)
                      const _EmptySectionNote(
                        icon: Icons.card_membership_rounded,
                        text: 'No packages assigned.',
                      )
                    else
                      for (final pkg in data.packages) ...[
                        Builder(
                          builder: (_) {
                            final total = pkg['lessonsTotal'] is num
                                ? (pkg['lessonsTotal'] as num).toInt()
                                : int.tryParse('${pkg['lessonsTotal']}') ?? 0;
                            final used = pkg['lessonsUsed'] is num
                                ? (pkg['lessonsUsed'] as num).toInt()
                                : int.tryParse('${pkg['lessonsUsed']}') ?? 0;
                            final rem = (total - used).clamp(0, 9999);
                            final name =
                                (pkg['package'] is Map
                                        ? pkg['package']['name']
                                        : null)
                                    ?.toString() ??
                                'Package';
                            final status = '${pkg['status'] ?? 'ACTIVE'}'
                                .toUpperCase();
                            return LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 16,
                              padding: const EdgeInsets.all(EngrewSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          name,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                      Text(
                                        status,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: status == 'ACTIVE'
                                              ? EngrewColors.liveLight
                                              : EngrewColors.mutedText(
                                                  theme.brightness,
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$used/$total used · $rem remaining',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: EngrewColors.mutedText(
                                        theme.brightness,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: total > 0
                                          ? (used / total).clamp(0.0, 1.0)
                                          : 0,
                                      minHeight: 6,
                                      backgroundColor: theme
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.1),
                                      color: EngrewColors.teal500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiMiniTile extends StatelessWidget {
  const _KpiMiniTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              color: EngrewColors.mutedText(theme.brightness),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySectionNote extends StatelessWidget {
  const _EmptySectionNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 18,
      padding: const EdgeInsets.all(EngrewSpacing.xl),
      child: Column(
        children: [
          Icon(icon, size: 30, color: EngrewColors.teal400),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: EngrewColors.mutedText(theme.brightness),
            ),
          ),
        ],
      ),
    );
  }
}
