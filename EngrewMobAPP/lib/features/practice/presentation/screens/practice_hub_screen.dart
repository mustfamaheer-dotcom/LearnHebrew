import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../providers/practice_providers.dart';

/// Unified Practice Hub (`S17` Homework + `S20` Games Arcade + Store shortcut).
class PracticeHubScreen extends ConsumerWidget {
  const PracticeHubScreen({super.key});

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
        appBar: AppBar(
          title: Text(l10n.navPractice),
          actions: [
            IconButton(
              icon: const Icon(Icons.storefront_outlined),
              tooltip: l10n.storeTitle,
              onPressed: () => context.push(AppRoutes.studentStore),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.practiceGamesTab),
              Tab(text: l10n.practiceHomeworkTab),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Games Tab
            gamesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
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
                    120,
                  ),
                  itemCount: games.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: EngrewSpacing.sm),
                  itemBuilder: (ctx, i) {
                    final game = games[i];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(EngrewSpacing.md),
                        leading: CircleAvatar(
                          backgroundColor: EngrewColors.olive500.withValues(
                            alpha: 0.16,
                          ),
                          child: const Icon(
                            Icons.extension_rounded,
                            color: EngrewColors.olive600,
                          ),
                        ),
                        title: Text(
                          game.localizedTitle(localeCode),
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          '${game.gameType} · ${game.levelCode} · +${game.pointsReward} XP',
                          style: theme.textTheme.labelSmall,
                        ),
                        trailing: FilledButton.tonal(
                          onPressed: () => context.push(switch (game.gameType) {
                            'QUIZ' => AppRoutes.quizPlayer,
                            'MATCHING' => AppRoutes.matchingPlayer,
                            'SPEED_ROUND' => AppRoutes.speedRoundPlayer,
                            'SENTENCE_BUILDER' ||
                            'WORD_SCRAMBLE' => AppRoutes.wordAssemblyPlayer,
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
              loading: () => const Center(child: CircularProgressIndicator()),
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
                    120,
                  ),
                  itemCount: homework.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: EngrewSpacing.sm),
                  itemBuilder: (ctx, i) {
                    final hw = homework[i];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          hw.isPending
                              ? Icons.assignment_outlined
                              : Icons.assignment_turned_in_rounded,
                          color: hw.isPending
                              ? EngrewColors.teal600
                              : EngrewColors.liveLight,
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
    );
  }
}
