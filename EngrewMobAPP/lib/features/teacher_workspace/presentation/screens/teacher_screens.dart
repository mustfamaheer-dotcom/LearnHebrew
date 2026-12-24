import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/teacher_workspace_repository.dart';

/// Teacher Today Hub (`S33`) with Quick Attendance & Complete Sheet (`S34`).
class TeacherTodayScreen extends ConsumerWidget {
  const TeacherTodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final calendarAsync = ref.watch(teacherCalendarProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navToday)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(teacherCalendarProvider);
          await ref.read(teacherCalendarProvider.future);
        },
        child: calendarAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
          data: (calendar) {
            if (calendar.lessons.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(EngrewSpacing.xxl),
                children: [
                  Text(
                    l10n.noUpcomingLesson,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                EngrewSpacing.lg,
                EngrewSpacing.md,
                EngrewSpacing.lg,
                120,
              ),
              itemCount: calendar.lessons.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EngrewSpacing.sm),
              itemBuilder: (ctx, i) {
                final lesson = calendar.lessons[i];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(EngrewSpacing.md),
                    leading: CircleAvatar(
                      backgroundColor: EngrewColors.teal500.withValues(
                        alpha: 0.14,
                      ),
                      child: Text('${lesson.durationMinutes}m'),
                    ),
                    title: Text(
                      lesson.studentName,
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      '${IsraelTime.formatDateShort(lesson.scheduledAt)} · '
                      '${IsraelTime.format12h(lesson.scheduledAt)} '
                      '${IsraelTime.abbreviation(lesson.scheduledAt)} · ${lesson.status}',
                    ),
                    trailing: lesson.status == 'SCHEDULED'
                        ? FilledButton.tonal(
                            onPressed: () =>
                                _openQuickAttendance(ctx, ref, lesson),
                            child: const Text('Manage'),
                          )
                        : Chip(
                            label: Text(
                              lesson.attendanceStatus ?? lesson.status,
                            ),
                            side: BorderSide.none,
                          ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _openQuickAttendance(
    BuildContext context,
    WidgetRef ref,
    TeacherLessonItem lesson,
  ) {
    return showModalBottomSheet<void>(
      context: context,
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
              Text(
                lesson.studentName,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: EngrewSpacing.md),
              Wrap(
                spacing: EngrewSpacing.sm,
                children: [
                  for (final status in const ['ATTENDED', 'ABSENT', 'EXCUSED'])
                    ActionChip(
                      label: Text(status),
                      onPressed: () async {
                        try {
                          await ref
                              .read(teacherWorkspaceRepositoryProvider)
                              .markAttendance(
                                lessonId: lesson.id,
                                status: status,
                              );
                          ref.invalidate(teacherCalendarProvider);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        } on AppFailure catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(
                              ctx,
                            ).showSnackBar(SnackBar(content: Text(e.message)));
                          }
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: EngrewSpacing.md),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Edit Hebrew / Nikud Notes'),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.push(AppRoutes.teacherNotesEdit(lesson.id));
                },
              ),
              const SizedBox(height: EngrewSpacing.sm),
              FilledButton.icon(
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('Complete Lesson (+50 XP)'),
                onPressed: () async {
                  try {
                    await ref
                        .read(teacherWorkspaceRepositoryProvider)
                        .completeLesson(lesson.id);
                    ref.invalidate(teacherCalendarProvider);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } on AppFailure catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx)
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
}

/// Teacher Availability Slot Matrix (`S35`).
class TeacherCalendarScreen extends ConsumerWidget {
  const TeacherCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final calendarAsync = ref.watch(teacherCalendarProvider);
    final auth = ref.watch(authControllerProvider);
    final teacherId = auth is AuthAuthenticated
        ? (auth.user.teacherProfileId ?? auth.user.id)
        : '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navCalendar)),
      body: calendarAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (calendar) {
          if (calendar.slots.isEmpty) {
            return Center(child: Text(l10n.noOpenSlots));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              120,
            ),
            itemCount: calendar.slots.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: EngrewSpacing.sm),
            itemBuilder: (ctx, i) {
              final slot = calendar.slots[i];
              return Card(
                child: ListTile(
                  leading: Icon(
                    slot.isBooked
                        ? Icons.event_busy_rounded
                        : Icons.event_available_rounded,
                    color: slot.isBooked
                        ? EngrewColors.teal600
                        : EngrewColors.liveLight,
                  ),
                  title: Text(IsraelTime.formatSlot12h(slot.startTime)),
                  subtitle: Text(
                    slot.date != null
                        ? IsraelTime.formatDateShort(slot.date!)
                        : 'Day ${slot.dayOfWeek}',
                  ),
                  trailing: slot.isBooked
                      ? const Chip(label: Text('Booked'), side: BorderSide.none)
                      : IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(teacherWorkspaceRepositoryProvider)
                                  .deleteSlot(
                                    teacherOrUserId: teacherId,
                                    slotId: slot.id,
                                  );
                              ref.invalidate(teacherCalendarProvider);
                            } on AppFailure catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text(e.message)),
                                );
                              }
                            }
                          },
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

/// Teacher My Students Roster (`S36`).
class TeacherStudentsScreen extends ConsumerWidget {
  const TeacherStudentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final studentsAsync = ref.watch(teacherStudentsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navStudents)),
      body: studentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (students) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            EngrewSpacing.lg,
            EngrewSpacing.md,
            EngrewSpacing.lg,
            120,
          ),
          itemCount: students.length,
          separatorBuilder: (_, _) => const SizedBox(height: EngrewSpacing.sm),
          itemBuilder: (ctx, i) {
            final s = students[i];
            return Card(
              child: ListTile(
                leading: EngrewAdaptiveImage(
                  src: s.avatarUrl,
                  size: 40,
                  apiOrigin: apiOrigin,
                  fallbackName: s.name,
                ),
                title: Text(s.name),
                subtitle: Text('${s.levelCode} · ${s.lessonsCount} lessons'),
              ),
            );
          },
        ),
      ),
    );
  }
}
