import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../student_core/data/student_extras_repository.dart';
import '../providers/practice_providers.dart';

/// Full-parity **Liquid Glass** Gamification Store, My Inventory (Equip/Unequip)
/// & XP Leaderboard (with `weekly` / `monthly` / `all_time` period switcher
/// and CEFR level filter chips).
class StoreLeaderboardScreen extends ConsumerStatefulWidget {
  const StoreLeaderboardScreen({super.key});

  @override
  ConsumerState<StoreLeaderboardScreen> createState() =>
      _StoreLeaderboardScreenState();
}

class _StoreLeaderboardScreenState
    extends ConsumerState<StoreLeaderboardScreen> {
  String _storeMode = 'SHOP'; // 'SHOP' | 'INVENTORY'
  String _lbPeriod = 'all_time'; // 'weekly' | 'monthly' | 'all_time'
  String _lbLevel = 'ALL';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final coinsAsync = ref.watch(myCoinsProvider);
    final itemsAsync = ref.watch(storeItemsProvider);
    final inventoryAsync = ref.watch(myInventoryProvider);
    final lbFuture = ref
        .watch(studentExtrasRepositoryProvider)
        .fetchLeaderboardFiltered(period: _lbPeriod, level: _lbLevel);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(l10n.storeTitle),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: Center(
                child: Chip(
                  avatar: const Icon(
                    Icons.monetization_on_rounded,
                    size: 16,
                    color: Color(0xFFF6DE96),
                  ),
                  label: Text(l10n.coinsBalance(coinsAsync.value ?? 0)),
                  side: BorderSide.none,
                ),
              ),
            ),
          ],
          bottom: TabBar(
            indicatorColor: const Color(0xFFD4AF37),
            labelColor: const Color(0xFFF6DE96),
            tabs: [
              Tab(text: l10n.storeTitle),
              Tab(text: l10n.leaderboardTitle),
            ],
          ),
        ),
        body: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: TabBarView(
              children: [
                // TAB 1: SHOP & MY INVENTORY (EQUIP)
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.sm,
                        EngrewSpacing.lg,
                        EngrewSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Shop'),
                            selected: _storeMode == 'SHOP',
                            onSelected: (_) =>
                                setState(() => _storeMode = 'SHOP'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('My Inventory'),
                            selected: _storeMode == 'INVENTORY',
                            onSelected: (_) =>
                                setState(() => _storeMode = 'INVENTORY'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _storeMode == 'SHOP'
                          ? itemsAsync.when(
                              loading: () => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              error: (err, _) =>
                                  Center(child: Text(err.toString())),
                              data: (items) => ListView.separated(
                                padding: const EdgeInsets.all(EngrewSpacing.lg),
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: EngrewSpacing.sm),
                                itemBuilder: (ctx, i) {
                                  final item = items[i];
                                  return LiquidGlassSurface(
                                    forceGlass: true,
                                    borderRadius: 20,
                                    padding: EdgeInsets.zero,
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: _rarityColor(
                                          item.rarity,
                                        ).withValues(alpha: 0.16),
                                        child: Text(
                                          item.badgeIcon ??
                                              (item.type == 'AVATAR_FRAME'
                                                  ? '🖼️'
                                                  : '✨'),
                                        ),
                                      ),
                                      title: Text(
                                        item.localizedName(localeCode),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      subtitle: Text(
                                        '${item.rarity} · ${item.coinCost} ${l10n.coinsLabel}',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      trailing: FilledButton.tonal(
                                        onPressed: () async {
                                          try {
                                            await ref
                                                .read(
                                                  practiceRepositoryProvider,
                                                )
                                                .redeemStoreItem(item.id);
                                            ref.invalidate(myCoinsProvider);
                                            ref.invalidate(myInventoryProvider);
                                            if (ctx.mounted) {
                                              ScaffoldMessenger.of(
                                                ctx,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(l10n.confirm),
                                                ),
                                              );
                                            }
                                          } on AppFailure catch (e) {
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
                                        child: Text(l10n.redeemAction),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            )
                          : inventoryAsync.when(
                              loading: () => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              error: (err, _) =>
                                  Center(child: Text(err.toString())),
                              data: (owned) => owned.isEmpty
                                  ? Center(
                                      child: Text(
                                        'No items unlocked yet. Redeem coins in the Shop!',
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    )
                                  : ListView.separated(
                                      padding: const EdgeInsets.all(
                                        EngrewSpacing.lg,
                                      ),
                                      itemCount: owned.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(
                                            height: EngrewSpacing.sm,
                                          ),
                                      itemBuilder: (ctx, i) {
                                        final item = owned[i];
                                        return LiquidGlassSurface(
                                          forceGlass: true,
                                          borderRadius: 20,
                                          padding: EdgeInsets.zero,
                                          child: ListTile(
                                            leading: CircleAvatar(
                                              backgroundColor: _rarityColor(
                                                item.rarity,
                                              ).withValues(alpha: 0.16),
                                              child: Text(
                                                item.badgeIcon ?? '🏅',
                                              ),
                                            ),
                                            title: Text(item.name),
                                            subtitle: Text(
                                              '${item.type} · ${item.rarity}',
                                            ),
                                            trailing: FilledButton(
                                              onPressed: () async {
                                                try {
                                                  await ref
                                                      .read(
                                                        studentExtrasRepositoryProvider,
                                                      )
                                                      .equipItem(
                                                        storeItemId:
                                                            item.storeItemId,
                                                        equip: !item.isEquipped,
                                                      );
                                                  ref.invalidate(
                                                    myInventoryProvider,
                                                  );
                                                } on AppFailure catch (e) {
                                                  if (ctx.mounted) {
                                                    ScaffoldMessenger.of(ctx)
                                                        .showSnackBar(
                                                          SnackBar(
                                                            content: Text(
                                                              e.message,
                                                            ),
                                                          ),
                                                        );
                                                  }
                                                }
                                              },
                                              child: Text(
                                                item.isEquipped
                                                    ? 'Unequip'
                                                    : 'Equip',
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                    ),
                  ],
                ),

                // TAB 2: LEADERBOARD WITH PERIOD & LEVEL FILTERS
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.sm,
                        EngrewSpacing.lg,
                        0,
                      ),
                      child: SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final p in const [
                              ('weekly', 'Weekly'),
                              ('monthly', 'Monthly'),
                              ('all_time', 'All Time'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(p.$2),
                                  selected: _lbPeriod == p.$1,
                                  onSelected: (_) =>
                                      setState(() => _lbPeriod = p.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        6,
                        EngrewSpacing.lg,
                        0,
                      ),
                      child: SizedBox(
                        height: 34,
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
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(lvl),
                                  selected: _lbLevel == lvl,
                                  onSelected: (_) =>
                                      setState(() => _lbLevel = lvl),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: FutureBuilder(
                        future: lbFuture,
                        builder: (ctx, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (snap.hasError) {
                            return Center(child: Text(snap.error.toString()));
                          }
                          final entries = snap.data ?? const [];
                          if (entries.isEmpty) {
                            return const Center(
                              child: Text('No leaderboard entries yet.'),
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.all(EngrewSpacing.lg),
                            itemCount: entries.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: EngrewSpacing.sm),
                            itemBuilder: (_, i) {
                              final entry = entries[i];
                              return LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 20,
                                padding: EdgeInsets.zero,
                                child: ListTile(
                                  leading: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 26,
                                        child: Text(
                                          '#${entry.rank}',
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                color: entry.rank <= 3
                                                    ? const Color(0xFFF6DE96)
                                                    : null,
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                      EngrewAdaptiveImage(
                                        src: entry.avatarUrl,
                                        size: 38,
                                        apiOrigin: apiOrigin,
                                        fallbackName: entry.name,
                                      ),
                                    ],
                                  ),
                                  title: Text(
                                    entry.name,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${entry.points} XP',
                                    style: const TextStyle(
                                      color: Color(0xFFF6DE96),
                                      fontWeight: FontWeight.w600,
                                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _rarityColor(String rarity) => switch (rarity.toUpperCase()) {
    'LEGENDARY' => const Color(0xFFD97706),
    'EPIC' => const Color(0xFF9333EA),
    'RARE' => EngrewColors.teal500,
    _ => EngrewColors.olive500,
  };
}
