import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

/// My Lessons Timeline (`S12`) with segmented Upcoming / Completed / Cancelled
/// views and atomic credit-refund cancellation.
class StudentLessonsScreen extends ConsumerWidget {
  const StudentLessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lessonsAsync = ref.watch(studentLessonsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navLessons),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.tabUpcoming),
              Tab(text: l10n.tabCompleted),
              Tab(text: l10n.tabCancelled),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(AppRoutes.studentBook),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.bookLesson),
        ),
        body: lessonsAsync.when(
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
                .where((l) => l.status == 'CANCELLED' || l.status == 'NO_SHOW')
                .toList(growable: false);

            return TabBarView(
              children: [
                _LessonsList(items: upcoming, allowCancel: true),
                _LessonsList(items: completed, allowCancel: false),
                _LessonsList(items: cancelled, allowCancel: false),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LessonsList extends ConsumerWidget {
  const _LessonsList({required this.items, required this.allowCancel});

  final List<LessonSummary> items;
  final bool allowCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (items.isEmpty) {
      return Center(
        child: Text(l10n.noLessonsInTab, style: theme.textTheme.bodyMedium),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        EngrewSpacing.lg,
        EngrewSpacing.md,
        EngrewSpacing.lg,
        120,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: EngrewSpacing.sm),
      itemBuilder: (ctx, i) {
        final lesson = items[i];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(EngrewSpacing.md),
            leading: CircleAvatar(
              backgroundColor: EngrewColors.teal500.withValues(alpha: 0.14),
              child: Text('${lesson.durationMinutes}m'),
            ),
            title: Text(lesson.teacherName, style: theme.textTheme.titleMedium),
            subtitle: Text(
              '${IsraelTime.formatDateShort(lesson.scheduledAt)} · '
              '${IsraelTime.format12h(lesson.scheduledAt)} '
              '${IsraelTime.abbreviation(lesson.scheduledAt)}',
              style: theme.textTheme.bodyMedium,
            ),
            trailing: allowCancel
                ? TextButton(
                    onPressed: () => _confirmCancel(ctx, ref, lesson.id),
                    child: Text(
                      l10n.cancelLesson,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  )
                : Chip(label: Text(lesson.status), side: BorderSide.none),
          ),
        );
      },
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
