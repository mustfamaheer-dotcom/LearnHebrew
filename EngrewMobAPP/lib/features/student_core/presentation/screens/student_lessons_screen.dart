import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/student_extras_repository.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

const _shortWeekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// Full-parity **Liquid Glass** Lessons Timeline (`S12`):
/// - Upcoming: Join Zoom, **Reschedule** (14-day picker + teacher slots),
///   **Google Calendar sync**, **Receipt**, Cancel.
/// - Completed: **Rate Lesson** (quality, pace, difficulty),
///   **Rate Teacher Survey** (overall, communication, knowledge, punctuality),
///   **Teacher Notes**, **Receipt**.
/// - Header: **Certificates** shortcut + **Book Lesson** pill.
class StudentLessonsScreen extends ConsumerWidget {
  const StudentLessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lessonsAsync = ref.watch(studentLessonsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(l10n.navLessons),
          actions: [
            IconButton(
              tooltip: 'Certificates',
              icon: Icon(
                Icons.workspace_premium_outlined,
                color: EngrewColors.goldText(Theme.of(context).brightness),
              ),
              onPressed: () => context.push(AppRoutes.studentCertificates),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: EngrewColors.olive500,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => context.push(AppRoutes.studentBook),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.bookLesson),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.tabUpcoming),
              Tab(text: l10n.tabCompleted),
              Tab(text: l10n.tabCancelled),
            ],
          ),
        ),
        body: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: lessonsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (lessons) {
                final upcoming = lessons
                    .where((l) => l.status == 'SCHEDULED')
                    .toList(growable: false);
                final completed = lessons
                    .where((l) => l.status == 'COMPLETED')
                    .toList(growable: false);
                final cancelled = lessons
                    .where(
                      (l) => l.status == 'CANCELLED' || l.status == 'NO_SHOW',
                    )
                    .toList(growable: false);

                return TabBarView(
                  children: [
                    _LessonsList(
                      items: upcoming,
                      mode: _LessonTabMode.upcoming,
                    ),
                    _LessonsList(
                      items: completed,
                      mode: _LessonTabMode.completed,
                    ),
                    _LessonsList(
                      items: cancelled,
                      mode: _LessonTabMode.cancelled,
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
}

enum _LessonTabMode { upcoming, completed, cancelled }

class _LessonsList extends ConsumerWidget {
  const _LessonsList({required this.items, required this.mode});

  final List<LessonSummary> items;
  final _LessonTabMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(EngrewSpacing.xl),
          child: LiquidGlassSurface(
            forceGlass: true,
            borderRadius: 24,
            padding: const EdgeInsets.all(EngrewSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: EngrewColors.teal500.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.calendar_today_rounded,
                    color: EngrewColors.teal400,
                    size: 28,
                  ),
                ),
                const SizedBox(height: EngrewSpacing.md),
                Text(
                  l10n.noLessonsInTab,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: EngrewSpacing.lg),
                EngrewButton(
                  label: l10n.bookLesson,
                  icon: Icons.add_rounded,
                  variant: EngrewButtonVariant.accent,
                  onPressed: () => context.push(AppRoutes.studentBook),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(studentLessonsProvider);
        await ref.read(studentLessonsProvider.future);
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          EngrewSpacing.lg,
          EngrewSpacing.md,
          EngrewSpacing.lg,
          128,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: EngrewSpacing.sm),
        itemBuilder: (ctx, i) {
          final lesson = items[i];
          return LiquidGlassSurface(
            forceGlass: true,
            borderRadius: EngrewRadii.lg,
            padding: const EdgeInsets.all(EngrewSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: EngrewColors.teal500.withValues(
                        alpha: 0.2,
                      ),
                      child: Text(
                        '${lesson.durationMinutes}m',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: EngrewSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.teacherName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${IsraelTime.formatDateShort(lesson.scheduledAt)} · '
                            '${IsraelTime.format12h(lesson.scheduledAt)} '
                            '${IsraelTime.abbreviation(lesson.scheduledAt)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Chip(label: Text(lesson.status), side: BorderSide.none),
                  ],
                ),
                if (mode == _LessonTabMode.upcoming) ...[
                  const SizedBox(height: EngrewSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if ((lesson.zoomLink ?? '').isNotEmpty)
                        FilledButton.tonalIcon(
                          onPressed: () {
                            final uri = Uri.tryParse(lesson.zoomLink!);
                            if (uri != null) {
                              launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                          icon: const Icon(Icons.videocam_rounded, size: 16),
                          label: const Text('Join Zoom'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => _openRescheduleSheet(ctx, ref, lesson),
                        icon: const Icon(Icons.schedule_rounded, size: 16),
                        label: const Text('Reschedule'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openGoogleCalendar(lesson),
                        icon: const Icon(Icons.event_rounded, size: 16),
                        label: const Text('Calendar'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openLessonReceiptSheet(ctx, lesson),
                        icon: const Icon(Icons.receipt_long_outlined, size: 16),
                        label: const Text('Receipt'),
                      ),
                      TextButton(
                        onPressed: () => _confirmCancel(ctx, ref, lesson.id),
                        child: Text(
                          l10n.cancelLesson,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
                if (mode == _LessonTabMode.completed) ...[
                  const SizedBox(height: EngrewSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => _openRateLessonSheet(ctx, ref, lesson),
                        icon: const Icon(Icons.star_rounded, size: 16),
                        label: const Text('Rate Lesson'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _openRateTeacherSheet(ctx, ref, lesson),
                        icon: const Icon(Icons.rate_review_outlined, size: 16),
                        label: const Text('Rate Teacher'),
                      ),
                      if ((lesson.teacherNotes ?? '').isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => _openNotesSheet(ctx, lesson),
                          icon: const Icon(Icons.notes_rounded, size: 16),
                          label: const Text('Notes'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => _openLessonReceiptSheet(ctx, lesson),
                        icon: const Icon(Icons.receipt_long_outlined, size: 16),
                        label: const Text('Receipt'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _openGoogleCalendar(LessonSummary lesson) {
    final start = lesson.scheduledAt.toUtc();
    final end = start.add(Duration(minutes: lesson.durationMinutes));
    String fmt(DateTime dt) =>
        '${dt.year.toString().padLeft(4, '0')}'
        '${dt.month.toString().padLeft(2, '0')}'
        '${dt.day.toString().padLeft(2, '0')}T'
        '${dt.hour.toString().padLeft(2, '0')}'
        '${dt.minute.toString().padLeft(2, '0')}00Z';
    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': 'Engrew Lesson with ${lesson.teacherName}',
      'dates': '${fmt(start)}/${fmt(end)}',
      'details': lesson.zoomLink ?? 'Live 1-on-1 Engrew lesson',
    });
    launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openLessonReceiptSheet(BuildContext context, LessonSummary lesson) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final refCode =
        'ENG-BKG-${lesson.scheduledAt.year}${lesson.scheduledAt.month.toString().padLeft(2, '0')}-${lesson.id.substring(0, lesson.id.length > 6 ? 6 : lesson.id.length).toUpperCase()}';
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(EngrewSpacing.md),
        padding: const EdgeInsets.all(EngrewSpacing.xl),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF061A22) : Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  color: EngrewColors.goldText(Theme.of(ctx).brightness),
                ),
                const SizedBox(width: 8),
                Text(
                  'Lesson Booking Receipt',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const Divider(),
            _KeyValueRow('Receipt #', refCode),
            _KeyValueRow('Teacher', lesson.teacherName),
            _KeyValueRow('Duration', '${lesson.durationMinutes} min'),
            _KeyValueRow(
              'Date & Time',
              '${IsraelTime.formatDateShort(lesson.scheduledAt)} · ${IsraelTime.format12h(lesson.scheduledAt)} ${IsraelTime.abbreviation(lesson.scheduledAt)}',
            ),
            _KeyValueRow('Status', lesson.status),
            const SizedBox(height: EngrewSpacing.md),
            EngrewButton(
              label: 'Done',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _openNotesSheet(BuildContext context, LessonSummary lesson) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(EngrewSpacing.md),
        padding: const EdgeInsets.all(EngrewSpacing.xl),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF061A22) : Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Teacher Notes · ${lesson.teacherName}',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                color: EngrewColors.goldText(Theme.of(ctx).brightness),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: EngrewSpacing.md),
            Text(
              lesson.teacherNotes ?? '',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Close',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _openRateLessonSheet(
    BuildContext context,
    WidgetRef ref,
    LessonSummary lesson,
  ) {
    int stars = 5;
    int pace = 3;
    int difficulty = 3;
    final commentCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: const EdgeInsets.all(EngrewSpacing.md),
          padding: EdgeInsets.fromLTRB(
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF061A22) : Colors.white,
            borderRadius: BorderRadius.circular(26),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Rate Lesson with ${lesson.teacherName}',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var s = 1; s <= 5; s++)
                      IconButton(
                        icon: Icon(
                          s <= stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: const Color(0xFFD4AF37),
                          size: 32,
                        ),
                        onPressed: () => setModalState(() => stars = s),
                      ),
                  ],
                ),
                const SizedBox(height: EngrewSpacing.sm),
                _RatingScaleRow(
                  label: 'Lesson Pace',
                  value: pace,
                  onChanged: (v) => setModalState(() => pace = v),
                ),
                const SizedBox(height: EngrewSpacing.xs),
                _RatingScaleRow(
                  label: 'Difficulty',
                  value: difficulty,
                  onChanged: (v) => setModalState(() => difficulty = v),
                ),
                const SizedBox(height: EngrewSpacing.md),
                TextField(
                  controller: commentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Share your feedback (optional)',
                  ),
                ),
                const SizedBox(height: EngrewSpacing.md),
                EngrewButton(
                  label: 'Submit Rating',
                  variant: EngrewButtonVariant.accent,
                  onPressed: () async {
                    try {
                      await ref
                          .read(studentExtrasRepositoryProvider)
                          .submitLessonFeedback(
                            lessonId: lesson.id,
                            qualityRating: stars,
                            paceRating: pace,
                            difficulty: difficulty,
                            comments: commentCtrl.text.trim(),
                          );
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Thank you for rating your lesson!'),
                          ),
                        );
                      }
                    } on AppFailure catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message)));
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

  void _openRateTeacherSheet(
    BuildContext context,
    WidgetRef ref,
    LessonSummary lesson,
  ) {
    int stars = 5;
    int communication = 5;
    int knowledge = 5;
    int punctuality = 5;
    final commentCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: const EdgeInsets.all(EngrewSpacing.md),
          padding: EdgeInsets.fromLTRB(
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF061A22) : Colors.white,
            borderRadius: BorderRadius.circular(26),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Teacher Survey · ${lesson.teacherName}',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var s = 1; s <= 5; s++)
                      IconButton(
                        icon: Icon(
                          s <= stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: const Color(0xFFD4AF37),
                          size: 32,
                        ),
                        onPressed: () => setModalState(() => stars = s),
                      ),
                  ],
                ),
                const SizedBox(height: EngrewSpacing.sm),
                _RatingScaleRow(
                  label: 'Communication',
                  value: communication,
                  onChanged: (v) => setModalState(() => communication = v),
                ),
                const SizedBox(height: EngrewSpacing.xs),
                _RatingScaleRow(
                  label: 'Subject Knowledge',
                  value: knowledge,
                  onChanged: (v) => setModalState(() => knowledge = v),
                ),
                const SizedBox(height: EngrewSpacing.xs),
                _RatingScaleRow(
                  label: 'Punctuality',
                  value: punctuality,
                  onChanged: (v) => setModalState(() => punctuality = v),
                ),
                const SizedBox(height: EngrewSpacing.md),
                TextField(
                  controller: commentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'How was your teacher? (optional)',
                  ),
                ),
                const SizedBox(height: EngrewSpacing.md),
                EngrewButton(
                  label: 'Submit Survey',
                  variant: EngrewButtonVariant.accent,
                  onPressed: () async {
                    try {
                      await ref
                          .read(studentExtrasRepositoryProvider)
                          .submitTeacherSurvey(
                            teacherId: lesson.teacherId,
                            overallRating: stars,
                            communication: communication,
                            knowledge: knowledge,
                            punctuality: punctuality,
                            comments: commentCtrl.text.trim(),
                          );
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Teacher survey submitted!'),
                          ),
                        );
                      }
                    } on AppFailure catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message)));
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

  void _openRescheduleSheet(
    BuildContext context,
    WidgetRef ref,
    LessonSummary lesson,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RescheduleSheet(lesson: lesson),
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    String lessonId,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: l10n.cancelLessonConfirmTitle,
      message: l10n.cancelLessonConfirmBody,
      confirmLabel: l10n.confirm,
      cancelLabel: l10n.cancel,
      icon: Icons.event_busy_rounded,
      isDestructive: true,
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref
          .read(studentCoreRepositoryProvider)
          .cancelLesson(lessonId: lessonId);
      ref.invalidate(studentLessonsProvider);
      ref.invalidate(studentDashboardProvider);
      ref.invalidate(studentWalletProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.lessonCancelledRefunded)));
      }
    } on AppFailure catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}

class _RatingScaleRow extends StatelessWidget {
  const _RatingScaleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        for (var i = 1; i <= 5; i++)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == value
                      ? EngrewColors.teal600
                      : theme.colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.6,
                        ),
                ),
                child: Text(
                  '$i',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: i == value ? Colors.white : null,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: EngrewColors.mutedText(theme.brightness),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RescheduleSheet extends ConsumerStatefulWidget {
  const _RescheduleSheet({required this.lesson});

  final LessonSummary lesson;

  @override
  ConsumerState<_RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends ConsumerState<_RescheduleSheet> {
  late DateTime _selectedDate;
  TeacherOpenSlot? _selectedSlot;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = IsraelTime.now().add(const Duration(days: 1));
    _selectedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  }

  List<DateTime> get _next14Days {
    final today = IsraelTime.now();
    return List.generate(14, (i) {
      final d = today.add(Duration(days: i + 1));
      return DateTime(d.year, d.month, d.day);
    });
  }

  Future<void> _confirm() async {
    final slot = _selectedSlot;
    if (slot == null) return;
    setState(() => _submitting = true);
    try {
      final utc = IsraelTime.slotToUtc(
        year: _selectedDate.year,
        month: _selectedDate.month,
        day: _selectedDate.day,
        startTime: slot.startTime,
      );
      await ref
          .read(studentExtrasRepositoryProvider)
          .rescheduleLesson(
            lessonId: widget.lesson.id,
            newTimeSlotId: slot.id,
            newScheduledAtUtc: utc,
          );
      ref.invalidate(studentLessonsProvider);
      ref.invalidate(studentDashboardProvider);
      ref.invalidate(openTeacherSlotsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Lesson rescheduled successfully with no extra charge!',
            ),
          ),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final slotsAsync = ref.watch(
      teacherSlotsForRescheduleProvider((
        teacherId: widget.lesson.teacherId,
        teacherName: widget.lesson.teacherName,
        avatarUrl: widget.lesson.teacherAvatarUrl,
      )),
    );
    final chosenDayOfWeek = _selectedDate.weekday % 7;

    return Container(
      height: 540,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF061A22) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.all(EngrewSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reschedule · ${widget.lesson.teacherName}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${widget.lesson.durationMinutes} min session · Israel Time',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: EngrewColors.mutedText(theme.brightness),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: EngrewSpacing.xs),

          // Zero-Charge Guarantee Banner
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: EngrewColors.liveLight.withValues(alpha: 0.12),
              border: Border.all(
                color: EngrewColors.liveLight.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: EngrewColors.liveLight,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Zero Additional Cost Guarantee — transfers your session without debiting balance.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: EngrewSpacing.md),

          // 14-Day Horizontal Date Strip
          SizedBox(
            height: 66,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _next14Days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final d = _next14Days[idx];
                final selected =
                    d.year == _selectedDate.year &&
                    d.month == _selectedDate.month &&
                    d.day == _selectedDate.day;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedDate = d;
                      _selectedSlot = null;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: selected
                          ? EngrewColors.teal700
                          : theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFFD4AF37)
                            : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _shortWeekdays[d.weekday % 7],
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: selected ? Colors.white70 : null,
                          ),
                        ),
                        Text(
                          '${d.day}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: selected ? Colors.white : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: EngrewSpacing.md),

          // Available Slots for Selected Date
          Expanded(
            child: slotsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (all) {
                final matching =
                    all
                        .where((s) => s.dayOfWeek == chosenDayOfWeek)
                        .toList(growable: false)
                      ..sort((a, b) => a.startTime.compareTo(b.startTime));
                if (matching.isEmpty) {
                  return Center(
                    child: Text(
                      'No open slots on ${_shortWeekdays[chosenDayOfWeek]}. Try another date above.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: EngrewColors.mutedText(theme.brightness),
                      ),
                    ),
                  );
                }
                return GridView.builder(
                  itemCount: matching.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.3,
                  ),
                  itemBuilder: (_, i) {
                    final slot = matching[i];
                    final selected = _selectedSlot?.id == slot.id;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedSlot = slot);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: selected
                              ? EngrewColors.teal700
                              : theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.45),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFFD4AF37)
                                : Colors.transparent,
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          IsraelTime.formatSlot12h(slot.startTime),
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : null,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: EngrewSpacing.md),
          EngrewButton(
            label: 'Confirm Reschedule',
            variant: EngrewButtonVariant.accent,
            isLoading: _submitting,
            onPressed: _selectedSlot == null ? null : _confirm,
          ),
        ],
      ),
    );
  }
}
