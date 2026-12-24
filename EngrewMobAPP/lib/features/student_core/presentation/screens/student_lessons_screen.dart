import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

/// Modern **Liquid Glass** Lessons Timeline (`S12`) with fixed header Book
/// action (never obscured by the floating tab bar!).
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
                    _LessonsList(items: upcoming, allowCancel: true),
                    _LessonsList(items: completed, allowCancel: false),
                    _LessonsList(items: cancelled, allowCancel: false),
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
          padding: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.all(EngrewSpacing.md),
            leading: CircleAvatar(
              backgroundColor: EngrewColors.teal500.withValues(alpha: 0.2),
              child: Text(
                '${lesson.durationMinutes}m',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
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
