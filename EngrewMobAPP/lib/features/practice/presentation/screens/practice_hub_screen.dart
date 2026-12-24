import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../providers/practice_providers.dart';

/// Modern **Liquid Glass** Practice Hub (`S17` Homework + `S20` Games Arcade).
class PracticeHubScreen extends ConsumerWidget {
  const PracticeHubScreen({super.key});

  (IconData, Color) _gameVisual(String gameType) {
    return switch (gameType) {
      'SPEED_ROUND' => (Icons.bolt_rounded, const Color(0xFFF59E0B)),
      'MATCHING' => (Icons.grid_view_rounded, const Color(0xFF0EA5E9)),
      'QUIZ' => (Icons.quiz_rounded, const Color(0xFFA855F7)),
      'SENTENCE_BUILDER' => (Icons.view_week_rounded, EngrewColors.teal400),
      'WORD_SCRAMBLE' => (Icons.spellcheck_rounded, const Color(0xFFEC4899)),
      _ => (Icons.style_rounded, EngrewColors.olive400),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final gamesAsync = ref.watch(gamesCatalogProvider);
    final dashboardAsync = ref.watch(studentDashboardProvider);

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
            indicatorColor: const Color(0xFFD4AF37),
            labelColor: const Color(0xFFF6DE96),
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
                // Games Tab
                gamesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(child: Text(err.toString())),
                  data: (games) {
                    if (games.isEmpty) {
                      return Center(child: Text(l10n.gamesEmpty));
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
                        final (icon, color) = _gameVisual(game.gameType);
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
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: const Color(0xFFF6DE96),
                                  ),
                                ),
                              ],
                            ),
                            trailing: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: EngrewColors.olive500,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  context.push(switch (game.gameType) {
                                    'QUIZ' => AppRoutes.quizPlayer,
                                    'MATCHING' => AppRoutes.matchingPlayer,
                                    'SPEED_ROUND' => AppRoutes.speedRoundPlayer,
                                    'SENTENCE_BUILDER' || 'WORD_SCRAMBLE' =>
                                      AppRoutes.wordAssemblyPlayer,
                                    _ => AppRoutes.gamePlayer,
                                  }, extra: game),
                              child: Text(l10n.playGame),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                // Homework Tab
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
                        return LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 20,
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            leading: Icon(
                              hw.isPending
                                  ? Icons.assignment_outlined
                                  : Icons.assignment_turned_in_rounded,
                              color: hw.isPending
                                  ? EngrewColors.teal400
                                  : EngrewColors.liveDark,
                            ),
                            title: Text(
                              hw.title,
                              style: theme.textTheme.titleMedium,
                            ),
                            subtitle: Text(
                              hw.percentage != null
                                  ? l10n.homeworkSubmittedScore(
                                      hw.percentage!.round(),
                                    )
                                  : hw.status,
                              style: theme.textTheme.labelSmall,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () =>
                                context.push(AppRoutes.homeworkSolve(hw.id)),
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
