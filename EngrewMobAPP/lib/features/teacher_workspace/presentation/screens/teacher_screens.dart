import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/teacher_workspace_repository.dart';

const List<String> _kDayShortNames = [
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
];

const List<String> _kDayFullNames = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/// Teacher Today & Scheduled Lessons Hub (`S33`) with Quick Attendance,
/// Complete Lesson, Game Unlock (`AttendanceAndGamesModal` parity), and
/// Share Instructor Profile (`TeacherShareModal` parity).
class TeacherTodayScreen extends ConsumerStatefulWidget {
  const TeacherTodayScreen({super.key});

  @override
  ConsumerState<TeacherTodayScreen> createState() => _TeacherTodayScreenState();
}

class _TeacherTodayScreenState extends ConsumerState<TeacherTodayScreen> {
  String _filter = 'ALL'; // ALL, TODAY, UPCOMING, COMPLETED
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final calendarAsync = ref.watch(teacherCalendarProvider);
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.navToday),
        backgroundColor: Colors.transparent,
        actions: [
          if (auth is AuthAuthenticated)
            IconButton(
              tooltip: 'Share Instructor Profile',
              icon: const Icon(Icons.share_rounded),
              onPressed: () => _openShareProfileSheet(
                context,
                firstName: auth.user.firstName,
                lastName: auth.user.lastName,
                avatarUrl: auth.user.avatarUrl,
                apiOrigin: apiOrigin,
              ),
            ),
        ],
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(teacherCalendarProvider);
              await ref.read(teacherCalendarProvider.future);
            },
            child: calendarAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(EngrewSpacing.lg),
                  child: LiquidGlassSurface(child: Text(err.toString())),
                ),
              ),
              data: (calendar) {
                final nowIl = IsraelTime.now();
                bool isToday(DateTime dt) {
                  final il = IsraelTime.fromDateTime(dt);
                  return il.year == nowIl.year &&
                      il.month == nowIl.month &&
                      il.day == nowIl.day;
                }

                final todayCount = calendar.lessons
                    .where((l) => isToday(l.scheduledAt))
                    .length;
                final scheduledCount = calendar.lessons
                    .where((l) => l.status == 'SCHEDULED')
                    .length;
                final completedCount = calendar.lessons
                    .where((l) => l.status == 'COMPLETED')
                    .length;
                final openSlotsCount = calendar.slots
                    .where((s) => !s.isBooked)
                    .length;

                final filtered = calendar.lessons.where((l) {
                  if (_filter == 'TODAY' && !isToday(l.scheduledAt)) {
                    return false;
                  }
                  if (_filter == 'UPCOMING' && l.status != 'SCHEDULED') {
                    return false;
                  }
                  if (_filter == 'COMPLETED' && l.status != 'COMPLETED') {
                    return false;
                  }
                  if (_search.trim().isNotEmpty) {
                    final q = _search.trim().toLowerCase();
                    if (!l.studentName.toLowerCase().contains(q) &&
                        !(l.studentEmail?.toLowerCase().contains(q) ?? false)) {
                      return false;
                    }
                  }
                  return true;
                }).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                    EngrewSpacing.lg,
                    120,
                  ),
                  children: [
                    // KPI Summary Strip
                    Row(
                      children: [
                        _KpiTile(
                          label: 'Today',
                          value: '$todayCount',
                          color: EngrewColors.teal500,
                        ),
                        const SizedBox(width: 8),
                        _KpiTile(
                          label: 'Scheduled',
                          value: '$scheduledCount',
                          color: EngrewColors.olive500,
                        ),
                        const SizedBox(width: 8),
                        _KpiTile(
                          label: 'Completed',
                          value: '$completedCount',
                          color: EngrewColors.liveLight,
                        ),
                        const SizedBox(width: 8),
                        _KpiTile(
                          label: 'Open Slots',
                          value: '$openSlotsCount',
                          color: EngrewColors.warningLight,
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.md),
                    // Search
                    TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: InputDecoration(
                        hintText: 'Search lessons by student...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: theme.brightness == Brightness.dark
                            ? EngrewColors.slate900.withValues(alpha: 0.7)
                            : Colors.white.withValues(alpha: 0.85),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(EngrewRadii.lg),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    // Filters
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children:
                            const [
                              ('ALL', 'All'),
                              ('TODAY', 'Today'),
                              ('UPCOMING', 'Upcoming'),
                              ('COMPLETED', 'Completed'),
                            ].map((entry) {
                              return Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 8,
                                ),
                                child: ChoiceChip(
                                  label: Text(entry.$2),
                                  selected: _filter == entry.$1,
                                  onSelected: (_) =>
                                      setState(() => _filter = entry.$1),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),
                    if (filtered.isEmpty)
                      LiquidGlassSurface(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            children: [
                              const Icon(Icons.event_note_rounded, size: 40),
                              const SizedBox(height: EngrewSpacing.sm),
                              Text(
                                l10n.noUpcomingLesson,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...filtered.map((lesson) {
                        final zoomUrl =
                            lesson.zoomLink ?? calendar.defaultZoomLink;
                        final statusColor = switch (lesson.attendanceStatus ??
                            lesson.status) {
                          'ATTENDED' || 'COMPLETED' => EngrewColors.liveLight,
                          'ABSENT' || 'CANCELLED' => EngrewColors.dangerLight,
                          'EXCUSED' => EngrewColors.warningLight,
                          _ => EngrewColors.teal500,
                        };
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: EngrewSpacing.sm,
                          ),
                          child: LiquidGlassSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    EngrewAdaptiveImage(
                                      src: lesson.studentAvatarUrl,
                                      size: 42,
                                      apiOrigin: apiOrigin,
                                      fallbackName: lesson.studentName,
                                    ),
                                    const SizedBox(width: EngrewSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            lesson.studentName,
                                            style: theme.textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${IsraelTime.formatDateShort(lesson.scheduledAt)} · '
                                            '${IsraelTime.format12h(lesson.scheduledAt)} '
                                            '${IsraelTime.abbreviation(lesson.scheduledAt)} · '
                                            '${lesson.durationMinutes}m',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    _PillTag(
                                      label:
                                          lesson.attendanceStatus ??
                                          lesson.status,
                                      color: statusColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: EngrewSpacing.md),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (zoomUrl != null &&
                                        zoomUrl.trim().isNotEmpty)
                                      FilledButton.tonalIcon(
                                        icon: const Icon(
                                          Icons.videocam_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Join Zoom'),
                                        onPressed: () =>
                                            _launchUrl(context, zoomUrl),
                                      ),
                                    OutlinedButton.icon(
                                      icon: const Icon(
                                        Icons.edit_note_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Notes'),
                                      onPressed: () => context.push(
                                        AppRoutes.teacherNotesEdit(lesson.id),
                                      ),
                                    ),
                                    FilledButton.icon(
                                      icon: const Icon(
                                        Icons.tune_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Manage'),
                                      onPressed: () => _openLessonManageSheet(
                                        context,
                                        lesson,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !(await canLaunchUrl(uri))) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Invalid meeting link.')));
      }
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openLessonManageSheet(
    BuildContext context,
    TeacherLessonItem lesson,
  ) async {
    String? selectedGameId;
    bool busy = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final gamesAsync = sheetRef.watch(teacherGamesProvider);
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    0,
                    EngrewSpacing.lg,
                    MediaQuery.of(ctx).viewInsets.bottom + EngrewSpacing.xl,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          lesson.studentName,
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${IsraelTime.formatDateShort(lesson.scheduledAt)} · '
                          '${IsraelTime.format12h(lesson.scheduledAt)} '
                          '${IsraelTime.abbreviation(lesson.scheduledAt)}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        Text(
                          'Record Attendance',
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        Wrap(
                          spacing: EngrewSpacing.sm,
                          children: const ['ATTENDED', 'ABSENT', 'EXCUSED'].map((
                            status,
                          ) {
                            final isCurrent = lesson.attendanceStatus == status;
                            return ChoiceChip(
                              label: Text(status),
                              selected: isCurrent,
                              onSelected: busy
                                  ? null
                                  : (_) async {
                                      setSheetState(() => busy = true);
                                      try {
                                        await ref
                                            .read(
                                              teacherWorkspaceRepositoryProvider,
                                            )
                                            .markAttendance(
                                              lessonId: lesson.id,
                                              status: status,
                                            );
                                        ref.invalidate(teacherCalendarProvider);
                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop();
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Attendance marked as $status.',
                                              ),
                                            ),
                                          );
                                        }
                                      } on AppFailure catch (e) {
                                        setSheetState(() => busy = false);
                                        if (ctx.mounted) {
                                          ScaffoldMessenger.of(
                                            ctx,
                                          ).showSnackBar(
                                            SnackBar(content: Text(e.message)),
                                          );
                                        }
                                      }
                                    },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        Text(
                          'Unlock Post-Lesson Practice Game',
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        gamesAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const SizedBox.shrink(),
                          data: (games) => Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedGameId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Select Game',
                                  ),
                                  items: games
                                      .map(
                                        (g) => DropdownMenuItem(
                                          value: g.id,
                                          child: Text(
                                            '${g.title} (${g.gameType})',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setSheetState(() => selectedGameId = v),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed:
                                    busy ||
                                        selectedGameId == null ||
                                        lesson.studentId.isEmpty
                                    ? null
                                    : () async {
                                        setSheetState(() => busy = true);
                                        try {
                                          await ref
                                              .read(
                                                teacherWorkspaceRepositoryProvider,
                                              )
                                              .unlockGameForStudent(
                                                gameId: selectedGameId!,
                                                studentId: lesson.studentId,
                                                lessonId: lesson.id,
                                              );
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Practice game unlocked for student!',
                                                    ),
                                                  ),
                                                );
                                          }
                                          setSheetState(() {
                                            busy = false;
                                            selectedGameId = null;
                                          });
                                        } on AppFailure catch (e) {
                                          setSheetState(() => busy = false);
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                                  SnackBar(
                                                    content: Text(e.message),
                                                  ),
                                                );
                                          }
                                        }
                                      },
                                child: const Text('Unlock'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.edit_note_rounded),
                          label: const Text(
                            'Structured Hebrew / Nikud Notes & Recording',
                          ),
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            context.push(AppRoutes.teacherNotesEdit(lesson.id));
                          },
                        ),
                        if (lesson.status == 'SCHEDULED') ...[
                          const SizedBox(height: EngrewSpacing.sm),
                          FilledButton.icon(
                            icon: const Icon(Icons.check_circle_rounded),
                            label: const Text('Complete Lesson (+50 XP)'),
                            onPressed: busy
                                ? null
                                : () async {
                                    setSheetState(() => busy = true);
                                    try {
                                      await ref
                                          .read(
                                            teacherWorkspaceRepositoryProvider,
                                          )
                                          .completeLesson(lesson.id);
                                      ref.invalidate(teacherCalendarProvider);
                                      if (ctx.mounted) {
                                        Navigator.of(ctx).pop();
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Lesson completed (+50 XP awarded)!',
                                                ),
                                              ),
                                            );
                                      }
                                    } on AppFailure catch (e) {
                                      setSheetState(() => busy = false);
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(content: Text(e.message)),
                                        );
                                      }
                                    }
                                  },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openShareProfileSheet(
    BuildContext context, {
    required String firstName,
    required String lastName,
    required String apiOrigin,
    String? avatarUrl,
  }) async {
    final slug = '${firstName.toLowerCase()}-${lastName.toLowerCase()}'.trim();
    final shareUrl = 'https://engrew.com/teacher/$slug';

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            EngrewSpacing.lg,
            0,
            EngrewSpacing.lg,
            EngrewSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  EngrewAdaptiveImage(
                    src: avatarUrl,
                    size: 52,
                    apiOrigin: apiOrigin,
                    fallbackName: '$firstName $lastName',
                  ),
                  const SizedBox(width: EngrewSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$firstName $lastName',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                        Text(
                          'Share Instructor Profile',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: EngrewSpacing.md),
              LiquidGlassSurface(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                borderRadius: EngrewRadii.md,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        shareUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy Link',
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: shareUrl));
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Profile link copied to clipboard!'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),
              FilledButton.icon(
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share via WhatsApp'),
                onPressed: () {
                  final text = Uri.encodeComponent(
                    'Hi! I invite you to learn with me 1-on-1 on Engrew Academy:\n$shareUrl',
                  );
                  _launchUrl(ctx, 'https://wa.me/?text=$text');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Teacher Availability Slot Matrix (`S35`) with Permanent Zoom Link,
/// 7-Day Selector, Period Filters, 1-Tap Open/Close, Bulk Open Slots,
/// Copy Day Schedule, and Clear Day.
class TeacherCalendarScreen extends ConsumerStatefulWidget {
  const TeacherCalendarScreen({super.key});

  @override
  ConsumerState<TeacherCalendarScreen> createState() =>
      _TeacherCalendarScreenState();
}

class _TeacherCalendarScreenState extends ConsumerState<TeacherCalendarScreen> {
  int _selectedDay = DateTime.now().weekday % 7; // 0 = Sun .. 6 = Sat
  String _periodFilter = 'ALL'; // ALL, MORNING, AFTERNOON, EVENING
  final _zoomCtrl = TextEditingController();
  bool _zoomInitialized = false;
  bool _savingZoom = false;

  @override
  void dispose() {
    _zoomCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final calendarAsync = ref.watch(teacherCalendarProvider);
    final auth = ref.watch(authControllerProvider);
    final teacherId = auth is AuthAuthenticated
        ? (auth.user.teacherProfileId ?? auth.user.id)
        : '';

    calendarAsync.whenData((data) {
      if (!_zoomInitialized && (data.defaultZoomLink?.isNotEmpty ?? false)) {
        _zoomInitialized = true;
        _zoomCtrl.text = data.defaultZoomLink!;
      }
    });

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.navCalendar),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Bulk Open Slots',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => _openBulkSlotsSheet(context, teacherId),
          ),
          IconButton(
            tooltip: 'Copy Day Schedule',
            icon: const Icon(Icons.copy_all_rounded),
            onPressed: () => _openCopyDaySheet(context, teacherId),
          ),
        ],
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(teacherCalendarProvider);
              await ref.read(teacherCalendarProvider.future);
            },
            child: calendarAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(EngrewSpacing.lg),
                  child: LiquidGlassSurface(child: Text(err.toString())),
                ),
              ),
              data: (calendar) {
                final daySlots = calendar.slots
                    .where((s) => s.dayOfWeek == _selectedDay)
                    .toList();
                final slotByStart = {for (final s in daySlots) s.startTime: s};
                final countsByDay = List<int>.filled(7, 0);
                for (final s in calendar.slots) {
                  if (s.dayOfWeek >= 0 && s.dayOfWeek < 7) {
                    countsByDay[s.dayOfWeek]++;
                  }
                }

                final visibleBlocks = kTeacherAvailabilitySlots25.where((b) {
                  if (_periodFilter == 'MORNING') {
                    return b.start.compareTo('12:00') < 0;
                  }
                  if (_periodFilter == 'AFTERNOON') {
                    return b.start.compareTo('12:00') >= 0 &&
                        b.start.compareTo('17:00') < 0;
                  }
                  if (_periodFilter == 'EVENING') {
                    return b.start.compareTo('17:00') >= 0;
                  }
                  return true;
                }).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                    EngrewSpacing.lg,
                    120,
                  ),
                  children: [
                    // Permanent Zoom Link Card
                    LiquidGlassSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.videocam_rounded,
                                size: 18,
                                color: EngrewColors.teal500,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Permanent Default Zoom Link',
                                style: theme.textTheme.titleSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _zoomCtrl,
                                  keyboardType: TextInputType.url,
                                  decoration: const InputDecoration(
                                    hintText: 'https://zoom.us/j/...',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: _savingZoom
                                    ? null
                                    : () => _saveDefaultZoom(teacherId),
                                child: Text(_savingZoom ? '...' : 'Save'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),

                    // 7-Day Selector Strip
                    SizedBox(
                      height: 68,
                      child: Row(
                        children: List.generate(7, (idx) {
                          final selected = _selectedDay == idx;
                          final count = countsByDay[idx];
                          final isDark = theme.brightness == Brightness.dark;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedDay = idx),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? (isDark
                                              ? EngrewColors.teal600
                                              : EngrewColors.teal800)
                                        : (isDark
                                              ? EngrewColors.slate900
                                                    .withValues(alpha: 0.7)
                                              : Colors.white.withValues(
                                                  alpha: 0.85,
                                                )),
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.md,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? EngrewColors.teal400
                                          : LiquidGlassTokens.rimBorderColor(
                                              theme.brightness,
                                            ),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _kDayShortNames[idx],
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: selected
                                              ? Colors.white
                                              : theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '$count',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? EngrewColors.olive200
                                              : EngrewColors.teal500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),

                    // Batch Actions Row
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          icon: const Icon(
                            Icons.calendar_month_rounded,
                            size: 16,
                          ),
                          label: const Text('Bulk Open'),
                          onPressed: () =>
                              _openBulkSlotsSheet(context, teacherId),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.copy_all_rounded, size: 16),
                          label: const Text('Copy Day'),
                          onPressed: () =>
                              _openCopyDaySheet(context, teacherId),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(
                            Icons.delete_sweep_rounded,
                            size: 16,
                            color: EngrewColors.dangerLight,
                          ),
                          label: const Text('Clear Day'),
                          onPressed: daySlots.any((s) => !s.isBooked)
                              ? () => _confirmClearDay(teacherId)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.sm),

                    // Period Filter Pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children:
                            const [
                              ('ALL', 'All Day'),
                              ('MORNING', 'Morning'),
                              ('AFTERNOON', 'Afternoon'),
                              ('EVENING', 'Evening'),
                            ].map((p) {
                              return Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 8,
                                ),
                                child: ChoiceChip(
                                  label: Text(p.$2),
                                  selected: _periodFilter == p.$1,
                                  onSelected: (_) =>
                                      setState(() => _periodFilter = p.$1),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),

                    // Interactive 25-min Slot Matrix
                    Text(
                      '${_kDayFullNames[_selectedDay]} Slots (Israel Time · Tap to toggle)',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleBlocks.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 2.15,
                          ),
                      itemBuilder: (ctx, i) {
                        final block = visibleBlocks[i];
                        final existing = slotByStart[block.start];
                        final isBooked = existing?.isBooked == true;
                        final isOpen = existing != null && !isBooked;
                        final isDark = theme.brightness == Brightness.dark;

                        final bgColor = isBooked
                            ? EngrewColors.teal600.withValues(alpha: 0.25)
                            : isOpen
                            ? EngrewColors.liveLight.withValues(alpha: 0.2)
                            : (isDark
                                  ? EngrewColors.slate900.withValues(
                                      alpha: 0.65,
                                    )
                                  : Colors.white.withValues(alpha: 0.85));

                        final borderColor = isBooked
                            ? EngrewColors.teal400
                            : isOpen
                            ? EngrewColors.liveLight
                            : LiquidGlassTokens.rimBorderColor(
                                theme.brightness,
                              );

                        return InkWell(
                          borderRadius: BorderRadius.circular(EngrewRadii.md),
                          onTap: isBooked
                              ? null
                              : () => _toggleSlot(
                                  teacherId: teacherId,
                                  block: block,
                                  existing: existing,
                                  defaultZoom: calendar.defaultZoomLink,
                                ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(
                                EngrewRadii.md,
                              ),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  IsraelTime.formatSlot12h(block.start),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: isOpen
                                        ? (isDark
                                              ? EngrewColors.liveDark
                                              : EngrewColors.teal900)
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                                Text(
                                  isBooked
                                      ? 'Booked'
                                      : isOpen
                                      ? 'Open ✓'
                                      : '+ Open',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isBooked
                                        ? EngrewColors.teal400
                                        : isOpen
                                        ? EngrewColors.liveLight
                                        : EngrewColors.mutedText(
                                            theme.brightness,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveDefaultZoom(String teacherId) async {
    final link = _zoomCtrl.text.trim();
    if (!link.startsWith('http://') && !link.startsWith('https://')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zoom link must start with https:// or http://'),
        ),
      );
      return;
    }
    setState(() => _savingZoom = true);
    try {
      await ref
          .read(teacherWorkspaceRepositoryProvider)
          .updateDefaultZoomLink(teacherOrUserId: teacherId, zoomLink: link);
      ref.invalidate(teacherCalendarProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permanent Zoom link saved!')),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _savingZoom = false);
    }
  }

  Future<void> _toggleSlot({
    required String teacherId,
    required ({String start, String end}) block,
    required TeacherSlotItem? existing,
    required String? defaultZoom,
  }) async {
    try {
      if (existing != null) {
        await ref
            .read(teacherWorkspaceRepositoryProvider)
            .deleteSlot(teacherOrUserId: teacherId, slotId: existing.id);
      } else {
        final zoom = _zoomCtrl.text.trim().isNotEmpty
            ? _zoomCtrl.text.trim()
            : (defaultZoom ?? '');
        if (!zoom.startsWith('http://') && !zoom.startsWith('https://')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please save your permanent Zoom link above before opening slots.',
              ),
            ),
          );
          return;
        }
        await ref
            .read(teacherWorkspaceRepositoryProvider)
            .addSlot(
              teacherOrUserId: teacherId,
              dayOfWeek: _selectedDay,
              startTime: block.start,
              endTime: block.end,
              zoomLink: zoom,
              saveAsDefault: true,
            );
      }
      ref.invalidate(teacherCalendarProvider);
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _confirmClearDay(String teacherId) async {
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Clear ${_kDayFullNames[_selectedDay]} Slots?',
      message:
          'Remove all unbooked open slots on ${_kDayFullNames[_selectedDay]}? Booked lessons are unaffected.',
      confirmLabel: 'Clear Day',
      cancelLabel: 'Cancel',
      icon: Icons.delete_sweep_rounded,
      isDestructive: true,
    );
    if (ok != true) return;
    try {
      final count = await ref
          .read(teacherWorkspaceRepositoryProvider)
          .clearDaySlots(teacherOrUserId: teacherId, dayOfWeek: _selectedDay);
      ref.invalidate(teacherCalendarProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Removed $count open slot(s).')));
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _openBulkSlotsSheet(
    BuildContext context,
    String teacherId,
  ) async {
    final selectedTimes = <String>{};
    final selectedDays = <int>{_selectedDay};
    String slotType = 'REGULAR';
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void applyPreset(String preset) {
            setSheetState(() {
              if (preset == 'CLEAR') {
                selectedTimes.clear();
                return;
              }
              for (final b in kTeacherAvailabilitySlots25) {
                if (preset == 'MORNING' && b.start.compareTo('12:00') < 0) {
                  selectedTimes.add(b.start);
                } else if (preset == 'AFTERNOON' &&
                    b.start.compareTo('12:00') >= 0 &&
                    b.start.compareTo('17:00') < 0) {
                  selectedTimes.add(b.start);
                } else if (preset == 'EVENING' &&
                    b.start.compareTo('17:00') >= 0) {
                  selectedTimes.add(b.start);
                } else if (preset == 'ALL') {
                  selectedTimes.add(b.start);
                }
              }
            });
          }

          final total = selectedTimes.length * selectedDays.length;

          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.82,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  0,
                  EngrewSpacing.lg,
                  EngrewSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Bulk Open Multiple Slots & Days',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    Expanded(
                      child: ListView(
                        children: [
                          Text(
                            '1. Select Time Slots (${selectedTimes.length})',
                            style: Theme.of(ctx).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                label: const Text('Morning'),
                                onPressed: () => applyPreset('MORNING'),
                              ),
                              ActionChip(
                                label: const Text('Afternoon'),
                                onPressed: () => applyPreset('AFTERNOON'),
                              ),
                              ActionChip(
                                label: const Text('Evening'),
                                onPressed: () => applyPreset('EVENING'),
                              ),
                              ActionChip(
                                label: const Text('All'),
                                onPressed: () => applyPreset('ALL'),
                              ),
                              ActionChip(
                                label: const Text('Clear'),
                                onPressed: () => applyPreset('CLEAR'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: kTeacherAvailabilitySlots25.map((b) {
                              final picked = selectedTimes.contains(b.start);
                              return FilterChip(
                                label: Text(b.start),
                                selected: picked,
                                onSelected: (_) => setSheetState(() {
                                  if (picked) {
                                    selectedTimes.remove(b.start);
                                  } else {
                                    selectedTimes.add(b.start);
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          Text(
                            '2. Apply to Days (${selectedDays.length})',
                            style: Theme.of(ctx).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: List.generate(7, (idx) {
                              final picked = selectedDays.contains(idx);
                              return FilterChip(
                                label: Text(_kDayShortNames[idx]),
                                selected: picked,
                                onSelected: (_) => setSheetState(() {
                                  if (picked) {
                                    selectedDays.remove(idx);
                                  } else {
                                    selectedDays.add(idx);
                                  }
                                }),
                              );
                            }),
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          Text(
                            '3. Repeat Mode',
                            style: Theme.of(ctx).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                value: 'REGULAR',
                                label: Text('Recurring Weekly'),
                              ),
                              ButtonSegment(
                                value: 'ONE_TIME',
                                label: Text('One-Time'),
                              ),
                            ],
                            selected: {slotType},
                            onSelectionChanged: (s) =>
                                setSheetState(() => slotType = s.first),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    FilledButton.icon(
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(
                        submitting ? 'Opening...' : 'Open $total Slots',
                      ),
                      onPressed: submitting || total == 0
                          ? null
                          : () async {
                              setSheetState(() => submitting = true);
                              try {
                                final payloadSlots = kTeacherAvailabilitySlots25
                                    .where(
                                      (b) => selectedTimes.contains(b.start),
                                    )
                                    .map(
                                      (b) => {
                                        'startTime': b.start,
                                        'endTime': b.end,
                                      },
                                    )
                                    .toList();
                                final added = await ref
                                    .read(teacherWorkspaceRepositoryProvider)
                                    .addSlotsBatch(
                                      teacherOrUserId: teacherId,
                                      daysOfWeek: selectedDays.toList()..sort(),
                                      slots: payloadSlots,
                                      slotType: slotType,
                                      zoomLink: _zoomCtrl.text.trim(),
                                    );
                                ref.invalidate(teacherCalendarProvider);
                                if (ctx.mounted) {
                                  Navigator.of(ctx).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Opened $added availability slot(s)!',
                                      ),
                                    ),
                                  );
                                }
                              } on AppFailure catch (e) {
                                setSheetState(() => submitting = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(e.message)),
                                  );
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

  Future<void> _openCopyDaySheet(BuildContext context, String teacherId) async {
    final targetDays = <int>{};
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              0,
              EngrewSpacing.lg,
              EngrewSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Copy ${_kDayFullNames[_selectedDay]} Schedule',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Select target days to copy all open slots from ${_kDayFullNames[_selectedDay]}.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: EngrewSpacing.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(7, (idx) {
                    if (idx == _selectedDay) return const SizedBox.shrink();
                    final picked = targetDays.contains(idx);
                    return FilterChip(
                      label: Text(_kDayFullNames[idx]),
                      selected: picked,
                      onSelected: (_) => setSheetState(() {
                        if (picked) {
                          targetDays.remove(idx);
                        } else {
                          targetDays.add(idx);
                        }
                      }),
                    );
                  }),
                ),
                const SizedBox(height: EngrewSpacing.lg),
                FilledButton.icon(
                  icon: const Icon(Icons.copy_all_rounded),
                  label: Text(
                    submitting
                        ? 'Copying...'
                        : 'Copy to ${targetDays.length} Day(s)',
                  ),
                  onPressed: submitting || targetDays.isEmpty
                      ? null
                      : () async {
                          setSheetState(() => submitting = true);
                          try {
                            final added = await ref
                                .read(teacherWorkspaceRepositoryProvider)
                                .copyDaySlots(
                                  teacherOrUserId: teacherId,
                                  sourceDayOfWeek: _selectedDay,
                                  targetDaysOfWeek: targetDays.toList()..sort(),
                                );
                            ref.invalidate(teacherCalendarProvider);
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Copied $added slot(s) to target days!',
                                  ),
                                ),
                              );
                            }
                          } on AppFailure catch (e) {
                            setSheetState(() => submitting = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Teacher My Students CRM & Progress Roster (`S36`) with Search, Level Filter,
/// Student Progress Detail Sheet, Open Level Exam, and Unlock Practice Game.
class TeacherStudentsScreen extends ConsumerStatefulWidget {
  const TeacherStudentsScreen({super.key});

  @override
  ConsumerState<TeacherStudentsScreen> createState() =>
      _TeacherStudentsScreenState();
}

class _TeacherStudentsScreenState extends ConsumerState<TeacherStudentsScreen> {
  String _search = '';
  String _levelFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final studentsAsync = ref.watch(teacherStudentsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.navStudents),
        backgroundColor: Colors.transparent,
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(teacherStudentsProvider);
              await ref.read(teacherStudentsProvider.future);
            },
            child: studentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(EngrewSpacing.lg),
                  child: LiquidGlassSurface(child: Text(err.toString())),
                ),
              ),
              data: (students) {
                final levels = <String>{
                  'ALL',
                  ...students.map((s) => s.levelCode),
                }.toList();

                final filtered = students.where((s) {
                  if (_levelFilter != 'ALL' && s.levelCode != _levelFilter) {
                    return false;
                  }
                  if (_search.trim().isNotEmpty) {
                    final q = _search.trim().toLowerCase();
                    if (!s.name.toLowerCase().contains(q) &&
                        !(s.email?.toLowerCase().contains(q) ?? false)) {
                      return false;
                    }
                  }
                  return true;
                }).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                    EngrewSpacing.lg,
                    120,
                  ),
                  children: [
                    TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: InputDecoration(
                        hintText: 'Search students by name or email...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: theme.brightness == Brightness.dark
                            ? EngrewColors.slate900.withValues(alpha: 0.7)
                            : Colors.white.withValues(alpha: 0.85),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(EngrewRadii.lg),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: levels.map((lvl) {
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(lvl),
                              selected: _levelFilter == lvl,
                              onSelected: (_) =>
                                  setState(() => _levelFilter = lvl),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),
                    if (filtered.isEmpty)
                      LiquidGlassSurface(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            children: [
                              const Icon(Icons.groups_outlined, size: 40),
                              const SizedBox(height: EngrewSpacing.sm),
                              Text(
                                'No students match your search.',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...filtered.map((s) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: EngrewSpacing.sm,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(EngrewRadii.xl),
                            onTap: () =>
                                _openStudentDetailSheet(context, s, apiOrigin),
                            child: LiquidGlassSurface(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      EngrewAdaptiveImage(
                                        src: s.avatarUrl,
                                        size: 44,
                                        apiOrigin: apiOrigin,
                                        fallbackName: s.name,
                                      ),
                                      const SizedBox(width: EngrewSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s.name,
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            if (s.email != null &&
                                                s.email!.isNotEmpty)
                                              Text(
                                                s.email!,
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                          ],
                                        ),
                                      ),
                                      _PillTag(
                                        label: s.levelCode,
                                        color: EngrewColors.teal500,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: EngrewSpacing.sm),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _PillTag(
                                        label:
                                            '${s.completedLessons}/${s.lessonsCount} lessons',
                                        color: EngrewColors.olive500,
                                      ),
                                      _PillTag(
                                        label:
                                            '${s.packageRemainingLessons} credits left',
                                        color: EngrewColors.liveLight,
                                      ),
                                      if (s.pendingHomework > 0)
                                        _PillTag(
                                          label:
                                              '${s.pendingHomework} HW to review',
                                          color: EngrewColors.warningLight,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openStudentDetailSheet(
    BuildContext context,
    TeacherStudentRow student,
    String apiOrigin,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final examsAsync = sheetRef.watch(teacherLevelExamsProvider);
          final gamesAsync = sheetRef.watch(teacherGamesProvider);
          String? selectedExamId;
          String? selectedGameId;
          bool busy = false;

          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              return SafeArea(
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.82,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      EngrewSpacing.lg,
                      0,
                      EngrewSpacing.lg,
                      EngrewSpacing.lg,
                    ),
                    child: ListView(
                      children: [
                        Row(
                          children: [
                            EngrewAdaptiveImage(
                              src: student.avatarUrl,
                              size: 52,
                              apiOrigin: apiOrigin,
                              fallbackName: student.name,
                            ),
                            const SizedBox(width: EngrewSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    student.name,
                                    style: Theme.of(ctx).textTheme.titleLarge,
                                  ),
                                  Text(
                                    '${student.levelCode}'
                                    '${student.email != null ? ' · ${student.email}' : ''}',
                                    style: Theme.of(ctx).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        Row(
                          children: [
                            _KpiTile(
                              label: 'Completed',
                              value: '${student.completedLessons}',
                              color: EngrewColors.liveLight,
                            ),
                            const SizedBox(width: 8),
                            _KpiTile(
                              label: 'Scheduled',
                              value: '${student.scheduledLessons}',
                              color: EngrewColors.teal500,
                            ),
                            const SizedBox(width: 8),
                            _KpiTile(
                              label: 'Credits',
                              value: '${student.packageRemainingLessons}',
                              color: EngrewColors.olive500,
                            ),
                            const SizedBox(width: 8),
                            _KpiTile(
                              label: 'HW',
                              value: '${student.homeworkTotal}',
                              color: EngrewColors.warningLight,
                            ),
                          ],
                        ),
                        const SizedBox(height: EngrewSpacing.lg),

                        // Open Level Exam
                        Text(
                          'Unlock Level Exam',
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        examsAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const SizedBox.shrink(),
                          data: (exams) => Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedExamId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Select Level Exam',
                                  ),
                                  items: exams
                                      .map(
                                        (e) => DropdownMenuItem(
                                          value: e.id,
                                          child: Text(
                                            '${e.title}${e.levelCode != null ? ' (${e.levelCode})' : ''}',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setSheetState(() => selectedExamId = v),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed: busy || selectedExamId == null
                                    ? null
                                    : () async {
                                        setSheetState(() => busy = true);
                                        try {
                                          await ref
                                              .read(
                                                teacherWorkspaceRepositoryProvider,
                                              )
                                              .openLevelExamForStudent(
                                                examId: selectedExamId!,
                                                studentId: student.id,
                                              );
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Level exam unlocked for student!',
                                                    ),
                                                  ),
                                                );
                                          }
                                          setSheetState(() {
                                            busy = false;
                                            selectedExamId = null;
                                          });
                                        } on AppFailure catch (e) {
                                          setSheetState(() => busy = false);
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                                  SnackBar(
                                                    content: Text(e.message),
                                                  ),
                                                );
                                          }
                                        }
                                      },
                                child: const Text('Open'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.md),

                        // Unlock Practice Game
                        Text(
                          'Unlock Practice Game',
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        gamesAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const SizedBox.shrink(),
                          data: (games) => Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedGameId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Select Practice Game',
                                  ),
                                  items: games
                                      .map(
                                        (g) => DropdownMenuItem(
                                          value: g.id,
                                          child: Text(
                                            '${g.title} (${g.gameType})',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setSheetState(() => selectedGameId = v),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed: busy || selectedGameId == null
                                    ? null
                                    : () async {
                                        setSheetState(() => busy = true);
                                        try {
                                          await ref
                                              .read(
                                                teacherWorkspaceRepositoryProvider,
                                              )
                                              .unlockGameForStudent(
                                                gameId: selectedGameId!,
                                                studentId: student.id,
                                              );
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Practice game unlocked for student!',
                                                    ),
                                                  ),
                                                );
                                          }
                                          setSheetState(() {
                                            busy = false;
                                            selectedGameId = null;
                                          });
                                        } on AppFailure catch (e) {
                                          setSheetState(() => busy = false);
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                                  SnackBar(
                                                    content: Text(e.message),
                                                  ),
                                                );
                                          }
                                        }
                                      },
                                child: const Text('Unlock'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),

                        // Recent Lessons
                        Text(
                          'Recent Lessons (${student.recentLessons.length})',
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        if (student.recentLessons.isEmpty)
                          Text(
                            'No lessons yet.',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          )
                        else
                          ...student.recentLessons.take(6).map((l) {
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text(
                                  '${IsraelTime.formatDateShort(l.scheduledAt)} · '
                                  '${IsraelTime.format12h(l.scheduledAt)}',
                                ),
                                subtitle: Text(
                                  '${l.status}'
                                  '${l.attendanceStatus != null ? ' · ${l.attendanceStatus}' : ''}',
                                ),
                                trailing: IconButton(
                                  tooltip: 'Edit Notes',
                                  icon: const Icon(Icons.edit_note_rounded),
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    context.push(
                                      AppRoutes.teacherNotesEdit(l.id),
                                    );
                                  },
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: LiquidGlassSurface(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        borderRadius: EngrewRadii.lg,
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _PillTag extends StatelessWidget {
  const _PillTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(EngrewRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
