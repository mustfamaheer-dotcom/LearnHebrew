import 'package:flutter/material.dart';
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
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/student_extras_repository.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

/// Full-parity **Liquid Glass** Lessons Timeline (`S12`):
/// - Upcoming: Join Zoom, **Reschedule**, **Google Calendar sync**, Cancel.
/// - Completed: **Rate Lesson**, **Rate Teacher Survey**, **Teacher Notes**.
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
              icon: const Icon(
                Icons.workspace_premium_outlined,
                color: Color(0xFFF6DE96),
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
            indicatorColor: const Color(0xFFD4AF37),
            labelColor: const Color(0xFFF6DE96),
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

    return ListView.separated(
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
                      onPressed: () => _openRateTeacherSheet(ctx, ref, lesson),
                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                      label: const Text('Rate Teacher'),
                    ),
                    if ((lesson.teacherNotes ?? '').isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () => _openNotesSheet(ctx, lesson),
                        icon: const Icon(Icons.notes_rounded, size: 16),
                        label: const Text('Notes'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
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

  void _openNotesSheet(BuildContext context, LessonSummary lesson) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(EngrewSpacing.md),
        padding: const EdgeInsets.all(EngrewSpacing.xl),
        decoration: BoxDecoration(
          color: const Color(0xFF061A22),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Teacher Notes · ${lesson.teacherName}',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                color: const Color(0xFFF6DE96),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: EngrewSpacing.md),
            Text(
              lesson.teacherNotes ?? '',
              style: const TextStyle(color: Colors.white),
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
    final commentCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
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
            color: const Color(0xFF061A22),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Rate Lesson with ${lesson.teacherName}',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var s = 1; s <= 5; s++)
                    IconButton(
                      icon: Icon(
                        s <= stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: const Color(0xFFF6DE96),
                        size: 32,
                      ),
                      onPressed: () => setModalState(() => stars = s),
                    ),
                ],
              ),
              TextField(
                controller: commentCtrl,
                style: const TextStyle(color: Colors.white),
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
    );
  }

  void _openRateTeacherSheet(
    BuildContext context,
    WidgetRef ref,
    LessonSummary lesson,
  ) {
    int stars = 5;
    final commentCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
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
            color: const Color(0xFF061A22),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Teacher Survey · ${lesson.teacherName}',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: EngrewSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var s = 1; s <= 5; s++)
                    IconButton(
                      icon: Icon(
                        s <= stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: const Color(0xFFF6DE96),
                        size: 32,
                      ),
                      onPressed: () => setModalState(() => stars = s),
                    ),
                ],
              ),
              TextField(
                controller: commentCtrl,
                style: const TextStyle(color: Colors.white),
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
    );
  }

  void _openRescheduleSheet(
    BuildContext context,
    WidgetRef ref,
    LessonSummary lesson,
  ) {
    showModalBottomSheet<void>(
      context: context,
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cancelLessonConfirmTitle),
        content: Text(l10n.cancelLessonConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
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

class _RescheduleSheet extends ConsumerWidget {
  const _RescheduleSheet({required this.lesson});

  final LessonSummary lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slotsAsync = ref.watch(openTeacherSlotsProvider);
    final theme = Theme.of(context);
    return Container(
      height: 440,
      decoration: const BoxDecoration(
        color: Color(0xFF061A22),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.all(EngrewSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reschedule · ${lesson.teacherName}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: EngrewSpacing.sm),
          Expanded(
            child: slotsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Text(
                err.toString(),
                style: const TextStyle(color: Colors.white70),
              ),
              data: (all) {
                final mine = all
                    .where((s) => s.teacherId == lesson.teacherId)
                    .toList(growable: false);
                if (mine.isEmpty) {
                  return const Center(
                    child: Text(
                      'No alternate open slots for this teacher right now.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: mine.length,
                  itemBuilder: (ctx, i) {
                    final slot = mine[i];
                    return ListTile(
                      title: Text(
                        IsraelTime.formatSlot12h(slot.startTime),
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        slot.date != null
                            ? IsraelTime.formatDateShort(slot.date!)
                            : 'Recurring Day ${slot.dayOfWeek}',
                        style: const TextStyle(color: Colors.white60),
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () async {
                          final now = IsraelTime.now();
                          final d =
                              slot.date ?? now.add(const Duration(days: 2));
                          final utc = IsraelTime.slotToUtc(
                            year: d.year,
                            month: d.month,
                            day: d.day,
                            startTime: slot.startTime,
                          );
                          try {
                            await ref
                                .read(studentExtrasRepositoryProvider)
                                .rescheduleLesson(
                                  lessonId: lesson.id,
                                  newTimeSlotId: slot.id,
                                  newScheduledAtUtc: utc,
                                );
                            ref.invalidate(studentLessonsProvider);
                            ref.invalidate(studentDashboardProvider);
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Lesson rescheduled!'),
                                ),
                              );
                            }
                          } on AppFailure catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                            }
                          }
                        },
                        child: const Text('Move Here'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
