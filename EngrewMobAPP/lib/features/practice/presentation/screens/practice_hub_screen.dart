import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../student_core/data/student_extras_repository.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../../domain/entities/practice_models.dart';

/// Full-parity **Liquid Glass** Practice Hub (`S17` Homework + `S20` Games Arcade)
/// with level/language filters and manual homework note submission.
class PracticeHubScreen extends ConsumerStatefulWidget {
  const PracticeHubScreen({super.key});

  @override
  ConsumerState<PracticeHubScreen> createState() => _PracticeHubScreenState();
}

class _PracticeHubScreenState extends ConsumerState<PracticeHubScreen> {
  String _levelFilter = 'ALL';
  String _langFilter = 'ALL';

  (IconData, Color) _gameVisual(String gameType, String title) {
    final t = title.toLowerCase();

    // Match specific game title/mechanic first so every card feels unique.
    if (t.contains('falling') || t.contains('נופלות')) {
      return (Icons.arrow_downward_rounded, const Color(0xFF14B8A6));
    }
    if (t.contains('missing letter') || t.contains('אותיות חסרות')) {
      return (Icons.abc_rounded, const Color(0xFFF472B6));
    }
    if (t.contains('odd one out') || t.contains('יוצא דופן')) {
      return (Icons.filter_center_focus_rounded, const Color(0xFFFB7185));
    }
    if (t.contains('speed') || t.contains('sprint') || t.contains('מהיר')) {
      return (Icons.bolt_rounded, const Color(0xFFF59E0B));
    }
    if (t.contains('travel') || t.contains('נסיעות') || t.contains('טיול')) {
      return (Icons.flight_takeoff_rounded, const Color(0xFF38BDF8));
    }
    if (t.contains('technology') ||
        t.contains('tech') ||
        t.contains('טכנולוג')) {
      return (Icons.memory_rounded, const Color(0xFF6366F1));
    }
    if (t.contains('restaurant') ||
        t.contains('cafe') ||
        t.contains('food') ||
        t.contains('מסעדה') ||
        t.contains('אוכל')) {
      return (Icons.restaurant_rounded, const Color(0xFFFB923C));
    }
    if (t.contains('apartment') ||
        t.contains('home') ||
        t.contains('דירה') ||
        t.contains('בית')) {
      return (Icons.home_work_rounded, const Color(0xFF2DD4BF));
    }
    if (t.contains('work') ||
        t.contains('business') ||
        t.contains('עבודה') ||
        t.contains('hi-tech')) {
      return (Icons.work_rounded, const Color(0xFFFBBF24));
    }
    if (t.contains('alphabet') ||
        t.contains('alef') ||
        t.contains('letters') ||
        t.contains('א-ב')) {
      return (Icons.translate_rounded, const Color(0xFF34D399));
    }
    if (t.contains('number') || t.contains('מספרים')) {
      return (Icons.pin_rounded, const Color(0xFF818CF8));
    }
    if (t.contains('shopping') || t.contains('market') || t.contains('קניות')) {
      return (Icons.shopping_bag_rounded, const Color(0xFFEC4899));
    }
    if (t.contains('greeting') || t.contains('intro') || t.contains('שלום')) {
      return (Icons.waving_hand_rounded, const Color(0xFFFDE047));
    }
    if (t.contains('verb') ||
        t.contains('tense') ||
        t.contains('פועל') ||
        t.contains('זמן')) {
      return (Icons.history_edu_rounded, const Color(0xFF60A5FA));
    }

    // Fallback by game type.
    return switch (gameType) {
      'SPEED_ROUND' => (Icons.bolt_rounded, const Color(0xFFF59E0B)),
      'MATCHING' => (Icons.grid_view_rounded, const Color(0xFF0EA5E9)),
      'QUIZ' => (Icons.quiz_rounded, const Color(0xFFA855F7)),
      'SENTENCE_BUILDER' => (Icons.view_week_rounded, EngrewColors.teal400),
      'WORD_SCRAMBLE' => (Icons.spellcheck_rounded, const Color(0xFFEC4899)),
      'PRONUNCIATION' => (
        Icons.record_voice_over_rounded,
        const Color(0xFF22D3EE),
      ),
      _ => (Icons.style_rounded, EngrewColors.olive400),
    };
  }

  void _openManualSubmitSheet(String homeworkId, String title) {
    final noteCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
              'Submit Homework · $title',
              style: Theme.of(ctx).textTheme.titleMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: EngrewSpacing.md),
            TextField(
              controller: noteCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Write your answer or note for your teacher...',
              ),
            ),
            const SizedBox(height: EngrewSpacing.md),
            EngrewButton(
              label: 'Submit Note',
              variant: EngrewButtonVariant.accent,
              onPressed: () async {
                if (noteCtrl.text.trim().isEmpty) return;
                try {
                  await ref
                      .read(studentExtrasRepositoryProvider)
                      .submitHomeworkNote(
                        homeworkId: homeworkId,
                        studentNote: noteCtrl.text.trim(),
                      );
                  ref.invalidate(studentDashboardProvider);
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Homework submitted to your teacher!'),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final dashboardAsync = ref.watch(studentDashboardProvider);
    final gamesFuture = ref
        .watch(studentExtrasRepositoryProvider)
        .fetchGamesFiltered(
          targetLanguage: _langFilter == 'ALL' ? null : _langFilter,
          level: _levelFilter == 'ALL' ? null : _levelFilter,
        );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(l10n.navPractice),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => context.push(AppRoutes.studentStore),
                icon: const Icon(
                  Icons.storefront_rounded,
                  size: 18,
                  color: Color(0xFFD4AF37),
                ),
                label: Text(l10n.storeTitle),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.practiceGamesTab),
              Tab(text: l10n.practiceHomeworkTab),
            ],
          ),
        ),
        body: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: TabBarView(
              children: [
                // Games Tab matching exact website backend targetLanguage/level logic
                Column(
                  children: [
                    // Row 1: Crisp 3-Column Frosted Language Selector (zero clipping!)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.sm,
                        EngrewSpacing.lg,
                        0,
                      ),
                      child: LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: EngrewRadii.pill,
                        padding: const EdgeInsets.all(4),
                        child: Row(
                          children: [
                            for (final lang in const [
                              ('ALL', 'All Languages'),
                              ('he', 'Hebrew'),
                              ('en', 'English'),
                            ])
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      setState(() => _langFilter = lang.$1),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        EngrewRadii.pill,
                                      ),
                                      color: _langFilter == lang.$1
                                          ? (theme.brightness == Brightness.dark
                                                ? EngrewColors.olive500
                                                : EngrewColors.teal800)
                                          : Colors.transparent,
                                    ),
                                    child: Text(
                                      lang.$2,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontSize: 12,
                                            fontWeight: _langFilter == lang.$1
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: _langFilter == lang.$1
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
                    ),
                    // Row 2: Dedicated Clean CEFR Level Pills
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        8,
                        EngrewSpacing.lg,
                        0,
                      ),
                      child: SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final lvl in const [
                              'ALL',
                              'A1',
                              'A2',
                              'B1',
                              'B2',
                              'C1',
                              'C2',
                              'NATIVE',
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    lvl == 'ALL' ? 'All Levels' : lvl,
                                  ),
                                  selected: _levelFilter == lvl,
                                  onSelected: (_) =>
                                      setState(() => _levelFilter = lvl),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: FutureBuilder<List<GameItem>>(
                        future: gamesFuture,
                        builder: (ctx, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (snap.hasError) {
                            return Center(child: Text(snap.error.toString()));
                          }
                          final games = snap.data ?? const <GameItem>[];

                          if (games.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(EngrewSpacing.xl),
                                child: LiquidGlassSurface(
                                  forceGlass: true,
                                  borderRadius: 22,
                                  padding: const EdgeInsets.all(
                                    EngrewSpacing.xl,
                                  ),
                                  child: Text(
                                    l10n.gamesEmpty,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium,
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
                            itemCount: games.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: EngrewSpacing.sm),
                            itemBuilder: (ctx, i) {
                              final game = games[i];
                              final (icon, color) = _gameVisual(
                                game.gameType,
                                '${game.title} ${game.titleHe}',
                              );
                              return LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 20,
                                padding: EdgeInsets.zero,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(
                                    EngrewSpacing.md,
                                  ),
                                  leading: Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: color.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Icon(icon, color: color, size: 24),
                                  ),
                                  title: Text(
                                    game.localizedTitle(localeCode),
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  subtitle: Row(
                                    children: [
                                      Text(
                                        '${game.levelCode} · ',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      Text(
                                        '+${game.pointsReward} XP',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: EngrewColors.goldText(
                                                theme.brightness,
                                              ),
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                  trailing: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: EngrewColors.olive500,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () => context.push(
                                      switch (game.gameType) {
                                        'QUIZ' => AppRoutes.quizPlayer,
                                        'MATCHING' => AppRoutes.matchingPlayer,
                                        'SPEED_ROUND' =>
                                          AppRoutes.speedRoundPlayer,
                                        'SENTENCE_BUILDER' || 'WORD_SCRAMBLE' =>
                                          AppRoutes.wordAssemblyPlayer,
                                        _ => AppRoutes.gamePlayer,
                                      },
                                      extra: game,
                                    ),
                                    child: Text(l10n.playGame),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // Homework Tab with Interactive Solver + Manual Note Submit
                dashboardAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(child: Text(err.toString())),
                  data: (dashboard) {
                    final homework = dashboard.recentHomework;
                    if (homework.isEmpty) {
                      return Center(child: Text(l10n.noPendingHomework));
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.md,
                        EngrewSpacing.lg,
                        128,
                      ),
                      itemCount: homework.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: EngrewSpacing.sm),
                      itemBuilder: (ctx, i) {
                        final hw = homework[i];
                        final isDone =
                            hw.status == 'SUBMITTED' || hw.status == 'REVIEWED';
                        return LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(EngrewSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    isDone
                                        ? Icons.check_circle_rounded
                                        : Icons.assignment_outlined,
                                    color: isDone
                                        ? EngrewColors.liveLight
                                        : const Color(0xFFF6DE96),
                                  ),
                                  const SizedBox(width: EngrewSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      hw.title,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  Chip(
                                    label: Text(hw.status),
                                    side: BorderSide.none,
                                  ),
                                ],
                              ),
                              if (!isDone) ...[
                                const SizedBox(height: EngrewSpacing.sm),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: () => context.push(
                                        AppRoutes.homeworkSolve(hw.id),
                                      ),
                                      icon: const Icon(
                                        Icons.auto_fix_high_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Interactive'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => _openManualSubmitSheet(
                                        hw.id,
                                        hw.title,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_note_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Submit Note'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    );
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
