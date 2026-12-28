import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../student_core/data/student_extras_repository.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../../domain/entities/practice_models.dart';
import '../providers/practice_providers.dart';

/// Full-parity **Liquid Glass** Rewards Store (live visual Avatar Frame &
/// Styled Nickname previews, exact redeem/own/equip/afford logic) +
/// **Level-Based Olympic Podium Leaderboard**.
class StoreLeaderboardScreen extends ConsumerStatefulWidget {
  const StoreLeaderboardScreen({super.key});

  @override
  ConsumerState<StoreLeaderboardScreen> createState() =>
      _StoreLeaderboardScreenState();
}

class _StoreLeaderboardScreenState
    extends ConsumerState<StoreLeaderboardScreen> {
  String _storeTypeFilter = 'ALL'; // 'ALL' | 'AVATAR_FRAME' | 'NICKNAME'
  String _storeRarityFilter =
      'ALL'; // 'ALL' | 'COMMON' | 'RARE' | 'EPIC' | 'LEGENDARY'
  String _lbPeriod = 'weekly'; // 'weekly' | 'monthly' | 'all_time'
  String? _lbLevelOverride; // null = auto student's enrolled level league
  String? _busyItemId;
  bool _showCoinHistory = false;

  Color _parseHex(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final v = int.tryParse('FF$clean', radix: 16);
      if (v != null) return Color(v);
    } else if (clean.length == 8) {
      final v = int.tryParse(clean, radix: 16);
      if (v != null) return Color(v);
    }
    return fallback;
  }

  Color _rarityColor(String rarity) => switch (rarity.toUpperCase()) {
    'LEGENDARY' => const Color(0xFFF59E0B),
    'EPIC' => const Color(0xFFA855F7),
    'RARE' => const Color(0xFF38BDF8),
    _ => const Color(0xFF94A3B8),
  };

  Future<void> _handleRedeem({
    required StoreCosmeticItem item,
    required String itemName,
    required int currentCoins,
  }) async {
    final after = currentCoins - item.coinCost;
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Redeem $itemName?',
      message:
          'Cost: ${item.coinCost} Coins\nBalance after purchase: $after Coins',
      confirmLabel: 'Redeem',
      cancelLabel: 'Cancel',
      icon: Icons.shopping_bag_rounded,
    );
    if (ok != true || !mounted) return;

    setState(() => _busyItemId = item.id);
    try {
      await ref.read(practiceRepositoryProvider).redeemStoreItem(item.id);
      ref.invalidate(myCoinsProvider);
      ref.invalidate(myCoinsSummaryProvider);
      ref.invalidate(myInventoryProvider);
      ref.invalidate(studentDashboardProvider);
      HapticFeedback.mediumImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$itemName unlocked! Tap Equip to wear it.')),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  Future<void> _handleEquip({
    required String storeItemId,
    required bool equip,
  }) async {
    setState(() => _busyItemId = storeItemId);
    try {
      await ref
          .read(studentExtrasRepositoryProvider)
          .equipItem(storeItemId: storeItemId, equip: equip);
      ref.invalidate(myInventoryProvider);
      HapticFeedback.selectionClick();
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busyItemId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final coinsSummary =
        ref.watch(myCoinsSummaryProvider).value ?? CoinsWalletSummary.empty;
    final itemsAsync = ref.watch(storeItemsProvider);
    final inventoryAsync = ref.watch(myInventoryProvider);
    final authState = ref.watch(authControllerProvider);
    final dashboard = ref.watch(studentDashboardProvider).value;

    final user = authState is AuthAuthenticated ? authState.user : null;
    final myStudentId = user?.studentLookupId;
    final myName = user?.fullName ?? 'Student';
    final myAvatar = user?.avatarUrl;
    final currentCoins = coinsSummary.coins;

    final inventoryMap = <String, InventoryCosmeticItem>{};
    for (final owned
        in inventoryAsync.value ?? const <InventoryCosmeticItem>[]) {
      inventoryMap[owned.storeItemId] = owned;
    }

    final myLevel = (dashboard?.levelCode ?? 'A1').toUpperCase();
    final activeLevel = _lbLevelOverride ?? myLevel;
    final lbAsync = ref.watch(
      filteredLeaderboardProvider((period: _lbPeriod, level: activeLevel)),
    );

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
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(EngrewRadii.pill),
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                    border: Border.all(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on_rounded,
                        size: 16,
                        color: Color(0xFFD4AF37),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        l10n.coinsBalance(currentCoins),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: EngrewColors.goldText(theme.brightness),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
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
        body: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: TabBarView(
              children: [
                // TAB 1: MODERN VISUAL COSMETICS STORE (2-Column Grid + Coin Stats & History)
                Column(
                  children: [
                    // Coin Earned / Spent / History Summary Strip
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.sm,
                        EngrewSpacing.lg,
                        0,
                      ),
                      child: LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Earned: +${coinsSummary.totalEarned}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: EngrewColors.liveLight,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Spent: -${coinsSummary.totalSpent}',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: const Color(0xFFF43F5E),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  onPressed: () => setState(
                                    () => _showCoinHistory = !_showCoinHistory,
                                  ),
                                  icon: Icon(
                                    _showCoinHistory
                                        ? Icons.expand_less_rounded
                                        : Icons.history_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    'History (${coinsSummary.transactions.length})',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            if (_showCoinHistory) ...[
                              const Divider(height: 10),
                              if (coinsSummary.transactions.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    'No coin transactions yet.',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                )
                              else
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 160,
                                  ),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    itemCount: coinsSummary.transactions.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 6),
                                    itemBuilder: (_, idx) {
                                      final tx = coinsSummary.transactions[idx];
                                      final pos = tx.amount >= 0;
                                      return Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              tx.description ?? tx.type,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall,
                                            ),
                                          ),
                                          Text(
                                            '${pos ? '+' : ''}${tx.amount} · Bal ${tx.coinsAfter}',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: pos
                                                      ? EngrewColors.liveLight
                                                      : const Color(0xFFF43F5E),
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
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
                            for (final f in const [
                              ('ALL', 'All'),
                              ('AVATAR_FRAME', 'Frames'),
                              ('NICKNAME', 'Nicknames'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(f.$2),
                                  selected: _storeTypeFilter == f.$1,
                                  onSelected: (_) =>
                                      setState(() => _storeTypeFilter = f.$1),
                                ),
                              ),
                            for (final r in const [
                              'COMMON',
                              'RARE',
                              'EPIC',
                              'LEGENDARY',
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    r[0] + r.substring(1).toLowerCase(),
                                  ),
                                  selected: _storeRarityFilter == r,
                                  onSelected: (_) => setState(
                                    () => _storeRarityFilter =
                                        _storeRarityFilter == r ? 'ALL' : r,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: itemsAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (err, _) => Center(child: Text(err.toString())),
                        data: (allItems) {
                          final items = allItems
                              .where((it) {
                                if (_storeTypeFilter != 'ALL' &&
                                    it.type != _storeTypeFilter) {
                                  return false;
                                }
                                if (_storeRarityFilter != 'ALL' &&
                                    it.rarity.toUpperCase() !=
                                        _storeRarityFilter) {
                                  return false;
                                }
                                return true;
                              })
                              .toList(growable: false);

                          if (items.isEmpty) {
                            return const Center(
                              child: Text('No items match these filters.'),
                            );
                          }

                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              EngrewSpacing.lg,
                              EngrewSpacing.md,
                              EngrewSpacing.lg,
                              64,
                            ),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.72,
                                ),
                            itemCount: items.length,
                            itemBuilder: (_, idx) {
                              final item = items[idx];
                              final rarityClr = _rarityColor(item.rarity);
                              final frameClr = _parseHex(
                                item.borderColor,
                                rarityClr,
                              );
                              final glowClr = _parseHex(
                                item.glowColor,
                                frameClr,
                              );
                              final nickClr = _parseHex(
                                item.nicknameColor,
                                frameClr,
                              );
                              final owned = inventoryMap[item.id];
                              final isOwned = owned != null;
                              final isEquipped = owned?.isEquipped == true;
                              final canAfford = currentCoins >= item.coinCost;
                              final isBusy = _busyItemId == item.id;
                              final displayName = item.localizedName(
                                localeCode,
                              );

                              return LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 24,
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Rarity Badge Pill
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              EngrewRadii.pill,
                                            ),
                                            color: rarityClr.withValues(
                                              alpha: 0.18,
                                            ),
                                            border: Border.all(
                                              color: rarityClr.withValues(
                                                alpha: 0.55,
                                              ),
                                            ),
                                          ),
                                          child: Text(
                                            item.rarity,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900,
                                              color: rarityClr,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                        if (isEquipped)
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            size: 18,
                                            color: EngrewColors.liveLight,
                                          ),
                                      ],
                                    ),
                                    const Spacer(),

                                    // Live Visual Preview Stage (Avatar Frame OR Styled Nickname!)
                                    Center(
                                      child: item.type == 'NICKNAME'
                                          ? Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 8,
                                                  ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                color: nickClr.withValues(
                                                  alpha: 0.14,
                                                ),
                                                border: Border.all(
                                                  color: nickClr.withValues(
                                                    alpha: 0.45,
                                                  ),
                                                ),
                                              ),
                                              child: Text(
                                                '${item.badgeIcon ?? '✨'} ${myName.split(' ').first}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: nickClr,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                  shadows: [
                                                    Shadow(
                                                      color: nickClr.withValues(
                                                        alpha: 0.55,
                                                      ),
                                                      blurRadius: 8,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            )
                                          : Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: SweepGradient(
                                                  colors: [
                                                    frameClr,
                                                    glowClr,
                                                    Colors.white.withValues(
                                                      alpha: 0.85,
                                                    ),
                                                    frameClr,
                                                  ],
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: glowClr.withValues(
                                                      alpha: 0.48,
                                                    ),
                                                    blurRadius: 18,
                                                    spreadRadius: 1,
                                                  ),
                                                ],
                                              ),
                                              child: EngrewAdaptiveImage(
                                                src: myAvatar,
                                                size: 64,
                                                apiOrigin: apiOrigin,
                                                fallbackName: myName,
                                              ),
                                            ),
                                    ),
                                    const Spacer(),

                                    // Item Name
                                    Text(
                                      displayName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 8),

                                    // Exact Website Action Button State
                                    if (isEquipped)
                                      SizedBox(
                                        height: 36,
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            shape: const StadiumBorder(),
                                            side: const BorderSide(
                                              color: EngrewColors.liveLight,
                                            ),
                                          ),
                                          onPressed: isBusy
                                              ? null
                                              : () => _handleEquip(
                                                  storeItemId: item.id,
                                                  equip: false,
                                                ),
                                          child: const Text(
                                            'Equipped',
                                            style: TextStyle(
                                              color: EngrewColors.liveLight,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      )
                                    else if (isOwned)
                                      SizedBox(
                                        height: 36,
                                        child: FilledButton(
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                EngrewColors.teal600,
                                            shape: const StadiumBorder(),
                                          ),
                                          onPressed: isBusy
                                              ? null
                                              : () => _handleEquip(
                                                  storeItemId: item.id,
                                                  equip: true,
                                                ),
                                          child: const Text(
                                            'Equip',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      )
                                    else if (canAfford)
                                      SizedBox(
                                        height: 36,
                                        child: FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                EngrewColors.olive500,
                                            foregroundColor: Colors.white,
                                            shape: const StadiumBorder(),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                          ),
                                          onPressed: isBusy
                                              ? null
                                              : () => _handleRedeem(
                                                  item: item,
                                                  itemName: displayName,
                                                  currentCoins: currentCoins,
                                                ),
                                          icon: const Icon(
                                            Icons.monetization_on_rounded,
                                            size: 14,
                                            color: Color(0xFFF6DE96),
                                          ),
                                          label: Text(
                                            '${item.coinCost}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      )
                                    else
                                      SizedBox(
                                        height: 36,
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            shape: const StadiumBorder(),
                                            side: BorderSide(
                                              color: Colors.white.withValues(
                                                alpha: 0.14,
                                              ),
                                            ),
                                          ),
                                          onPressed: null,
                                          icon: const Icon(
                                            Icons.lock_outline_rounded,
                                            size: 13,
                                          ),
                                          label: Text(
                                            '${item.coinCost} Coins',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // TAB 2: MODERN LIQUID GLASS PODIUM LEADERBOARD
                Builder(
                  builder: (ctx) {
                    final entries = lbAsync.value ?? const <LeaderboardEntry>[];
                    final myIndex = myStudentId == null
                        ? -1
                        : entries.indexWhere((e) => e.studentId == myStudentId);
                    final myEntry = myIndex >= 0 ? entries[myIndex] : null;
                    final top3 = entries.take(3).toList(growable: false);
                    final rest = entries.length > 3
                        ? entries.sublist(3)
                        : const <LeaderboardEntry>[];

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.sm,
                        EngrewSpacing.lg,
                        64,
                      ),
                      children: [
                        LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: EngrewRadii.pill,
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            children: [
                              for (final p in const [
                                ('weekly', 'This Week'),
                                ('monthly', 'This Month'),
                                ('all_time', 'All-Time'),
                              ])
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _lbPeriod = p.$1);
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          EngrewRadii.pill,
                                        ),
                                        gradient: _lbPeriod == p.$1
                                            ? const LinearGradient(
                                                colors: [
                                                  EngrewColors.teal600,
                                                  EngrewColors.olive500,
                                                ],
                                              )
                                            : null,
                                      ),
                                      child: Text(
                                        p.$2,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: _lbPeriod == p.$1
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
                        const SizedBox(height: EngrewSpacing.sm),
                        SizedBox(
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text('My League ($myLevel)'),
                                  selected: activeLevel == myLevel,
                                  onSelected: (_) =>
                                      setState(() => _lbLevelOverride = null),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: const Text('All Levels'),
                                  selected: activeLevel == 'ALL',
                                  onSelected: (_) =>
                                      setState(() => _lbLevelOverride = 'ALL'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 22,
                          padding: const EdgeInsets.all(EngrewSpacing.md),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFF6DE96),
                                      Color(0xFFD4AF37),
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.emoji_events_rounded,
                                  color: Color(0xFF04222D),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: EngrewSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activeLevel == 'ALL'
                                          ? 'Academy-Wide Rankings'
                                          : 'Level $activeLevel League',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      myEntry != null
                                          ? 'Your Rank: #${myEntry.rank} of ${entries.length} · ${myEntry.points} XP'
                                          : 'Competing against ${entries.length} peers in this league',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: const Color(0xFFF6DE96),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),
                        if (lbAsync.isLoading && !lbAsync.hasValue)
                          const Padding(
                            padding: EdgeInsets.all(EngrewSpacing.xxxl),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (lbAsync.hasError && !lbAsync.hasValue)
                          Center(child: Text(lbAsync.error.toString()))
                        else if (entries.isEmpty)
                          LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 22,
                            padding: const EdgeInsets.all(EngrewSpacing.xl),
                            child: const Text(
                              'No leaderboard entries yet for this league.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        else ...[
                          if (top3.isNotEmpty)
                            _LeaderboardPodium(
                              top3: top3,
                              apiOrigin: apiOrigin,
                              myStudentId: myStudentId,
                            ),
                          const SizedBox(height: EngrewSpacing.lg),
                          for (final entry in rest)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: EngrewSpacing.sm,
                              ),
                              child: _LeaderboardRow(
                                entry: entry,
                                isMe:
                                    myStudentId != null &&
                                    entry.studentId == myStudentId,
                                apiOrigin: apiOrigin,
                              ),
                            ),
                        ],
                      ],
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

class _LeaderboardPodium extends StatelessWidget {
  const _LeaderboardPodium({
    required this.top3,
    required this.apiOrigin,
    this.myStudentId,
  });

  final List<LeaderboardEntry> top3;
  final String apiOrigin;
  final String? myStudentId;

  @override
  Widget build(BuildContext context) {
    final first = top3.isNotEmpty ? top3[0] : null;
    final second = top3.length > 1 ? top3[1] : null;
    final third = top3.length > 2 ? top3[2] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: second != null
              ? _PodiumSpot(
                  entry: second,
                  medalColor: const Color(0xFFCBD5E1),
                  pedestalHeight: 68,
                  avatarSize: 54,
                  apiOrigin: apiOrigin,
                  isMe: myStudentId != null && second.studentId == myStudentId,
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: first != null
              ? _PodiumSpot(
                  entry: first,
                  medalColor: const Color(0xFFF6DE96),
                  pedestalHeight: 92,
                  avatarSize: 68,
                  apiOrigin: apiOrigin,
                  isCrown: true,
                  isMe: myStudentId != null && first.studentId == myStudentId,
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: third != null
              ? _PodiumSpot(
                  entry: third,
                  medalColor: const Color(0xFFD97706),
                  pedestalHeight: 54,
                  avatarSize: 50,
                  apiOrigin: apiOrigin,
                  isMe: myStudentId != null && third.studentId == myStudentId,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _PodiumSpot extends StatelessWidget {
  const _PodiumSpot({
    required this.entry,
    required this.medalColor,
    required this.pedestalHeight,
    required this.avatarSize,
    required this.apiOrigin,
    this.isCrown = false,
    this.isMe = false,
  });

  final LeaderboardEntry entry;
  final Color medalColor;
  final double pedestalHeight;
  final double avatarSize;
  final String apiOrigin;
  final bool isCrown;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isCrown)
          const Icon(
            Icons.workspace_premium_rounded,
            color: Color(0xFFF6DE96),
            size: 26,
          ),
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: medalColor, width: isCrown ? 2.6 : 2.0),
            boxShadow: [
              BoxShadow(
                color: medalColor.withValues(alpha: isCrown ? 0.42 : 0.24),
                blurRadius: 16,
              ),
            ],
          ),
          child: EngrewAdaptiveImage(
            src: entry.avatarUrl,
            size: avatarSize,
            apiOrigin: apiOrigin,
            fallbackName: entry.name,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isMe ? 'You' : entry.name.split(' ').first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          '${entry.points} XP',
          style: theme.textTheme.labelSmall?.copyWith(
            color: medalColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: pedestalHeight,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                medalColor.withValues(alpha: 0.26),
                EngrewColors.teal900.withValues(alpha: 0.55),
              ],
            ),
            border: Border.all(color: medalColor.withValues(alpha: 0.42)),
          ),
          child: Text(
            '#${entry.rank}',
            style: theme.textTheme.titleLarge?.copyWith(
              color: medalColor,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.entry,
    required this.isMe,
    required this.apiOrigin,
  });

  final LeaderboardEntry entry;
  final bool isMe;
  final String apiOrigin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: isMe
            ? Border.all(color: const Color(0xFFF6DE96), width: 1.5)
            : null,
      ),
      child: LiquidGlassSurface(
        forceGlass: true,
        borderRadius: 19,
        padding: const EdgeInsets.symmetric(
          horizontal: EngrewSpacing.md,
          vertical: EngrewSpacing.sm,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                '#${entry.rank}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isMe ? const Color(0xFFF6DE96) : null,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            EngrewAdaptiveImage(
              src: entry.avatarUrl,
              size: 42,
              apiOrigin: apiOrigin,
              fallbackName: entry.name,
            ),
            const SizedBox(width: EngrewSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: const Color(0xFFD4AF37)
                                .withValues(alpha: 0.25),
                          ),
                          child: const Text(
                            'YOU',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFF6DE96),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if ((entry.levelCode ?? '').isNotEmpty)
                        Text(
                          'Level ${entry.levelCode}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: EngrewColors.teal300,
                          ),
                        ),
                      if (entry.streakDays > 0) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 13,
                          color: EngrewColors.olive400,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${entry.streakDays}d',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: EngrewColors.olive400,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Text(
              '${entry.points} XP',
              style: theme.textTheme.titleSmall?.copyWith(
                color: const Color(0xFFF6DE96),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
