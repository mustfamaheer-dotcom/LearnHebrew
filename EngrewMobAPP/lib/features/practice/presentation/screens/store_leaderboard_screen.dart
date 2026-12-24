import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../providers/practice_providers.dart';

/// Combined Gamification Rewards Store (`S27`) & XP Leaderboard (`S28`).
class StoreLeaderboardScreen extends ConsumerWidget {
  const StoreLeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final coinsAsync = ref.watch(myCoinsProvider);
    final itemsAsync = ref.watch(storeItemsProvider);
    final leaderboardAsync = ref.watch(leaderboardProvider('all_time'));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.storeTitle),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: Center(
                child: Chip(
                  avatar: const Icon(
                    Icons.monetization_on_rounded,
                    size: 16,
                    color: EngrewColors.warningLight,
                  ),
                  label: Text(l10n.coinsBalance(coinsAsync.value ?? 0)),
                  side: BorderSide.none,
                ),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.storeTitle),
              Tab(text: l10n.leaderboardTitle),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Store Items
            itemsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (items) => ListView.separated(
                padding: const EdgeInsets.all(EngrewSpacing.lg),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: EngrewSpacing.sm),
                itemBuilder: (ctx, i) {
                  final item = items[i];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _rarityColor(item.rarity)
                            .withValues(alpha: 0.16),
                        child: Text(
                          item.badgeIcon ??
                              (item.type == 'AVATAR_FRAME' ? '🖼️' : '✨'),
                        ),
                      ),
                      title: Text(
                        item.localizedName(localeCode),
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        '${item.rarity} · ${item.coinCost} ${l10n.coinsLabel}',
                        style: theme.textTheme.labelSmall,
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () async {
                          try {
                            await ref
                                .read(practiceRepositoryProvider)
                                .redeemStoreItem(item.id);
                            ref.invalidate(myCoinsProvider);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(l10n.confirm)),
                              );
                            }
                          } on AppFailure catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                            }
                          }
                        },
                        child: Text(l10n.redeemAction),
                      ),
                    ),
                  );
                },
              ),
            ),
            // Leaderboard
            leaderboardAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (entries) => ListView.separated(
                padding: const EdgeInsets.all(EngrewSpacing.lg),
                itemCount: entries.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: EngrewSpacing.sm),
                itemBuilder: (ctx, i) {
                  final entry = entries[i];
                  return Card(
                    child: ListTile(
                      leading: SizedBox(
                        width: 68,
                        child: Row(
                          children: [
                            Text(
                              '#${entry.rank}',
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(width: 8),
                            EngrewAdaptiveImage(
                              src: entry.avatarUrl,
                              size: 36,
                              apiOrigin: apiOrigin,
                              fallbackName: entry.name,
                            ),
                          ],
                        ),
                      ),
                      title: Text(
                        entry.name,
                        style: theme.textTheme.titleMedium,
                      ),
                      trailing: Text(
                        '${entry.points} ${l10n.xpLabel}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: EngrewColors.teal600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _rarityColor(String rarity) {
    return switch (rarity.toUpperCase()) {
      'RARE' => EngrewColors.rarityRare,
      'EPIC' => EngrewColors.rarityEpic,
      'LEGENDARY' => EngrewColors.rarityLegendary,
      _ => EngrewColors.rarityCommon,
    };
  }
}
