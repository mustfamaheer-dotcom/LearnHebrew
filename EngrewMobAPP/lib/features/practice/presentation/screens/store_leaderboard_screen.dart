import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../student_core/data/student_extras_repository.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../../domain/entities/practice_models.dart';
import '../providers/practice_providers.dart';

/// Full-parity **Liquid Glass** Rewards Store, My Inventory (Equip/Unequip)
/// & **Level-Based Olympic Podium Leaderboard** matching the website's exact
/// league logic and displaying real student names, avatars, streaks, and XP.
class StoreLeaderboardScreen extends ConsumerStatefulWidget {
  const StoreLeaderboardScreen({super.key});

  @override
  ConsumerState<StoreLeaderboardScreen> createState() =>
      _StoreLeaderboardScreenState();
}

class _StoreLeaderboardScreenState
    extends ConsumerState<StoreLeaderboardScreen> {
  String _storeMode = 'SHOP'; // 'SHOP' | 'INVENTORY'
  String _lbPeriod = 'weekly'; // 'weekly' | 'monthly' | 'all_time'
  String? _lbLevelOverride; // null = auto student's enrolled level league

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final coinsAsync = ref.watch(myCoinsProvider);
    final itemsAsync = ref.watch(storeItemsProvider);
    final inventoryAsync = ref.watch(myInventoryProvider);
    final authState = ref.watch(authControllerProvider);
    final dashboard = ref.watch(studentDashboardProvider).value;

    final myStudentId = authState is AuthAuthenticated
        ? authState.user.studentLookupId
        : null;
    final myLevel = (dashboard?.levelCode ?? 'A1').toUpperCase();
    final activeLevel = _lbLevelOverride ?? myLevel;

    final lbFuture = ref
        .watch(studentExtrasRepositoryProvider)
        .fetchLeaderboardFiltered(period: _lbPeriod, level: activeLevel);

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

                // TAB 2: MODERN LIQUID GLASS PODIUM LEADERBOARD (Exact Website Logic!)
                FutureBuilder<List<LeaderboardEntry>>(
                  future: lbFuture,
                  builder: (ctx, snap) {
                    final entries = snap.data ?? const <LeaderboardEntry>[];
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
                        // Season Switcher Pills (This Week / This Month / All-Time)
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

                        // League Switcher (My League default + All toggle)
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

                        // Current Standing Banner (mirrors website banner)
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

                        if (snap.connectionState == ConnectionState.waiting)
                          const Padding(
                            padding: EdgeInsets.all(EngrewSpacing.xxxl),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (snap.hasError)
                          Center(child: Text(snap.error.toString()))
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
                          // Olympic Top 3 Podium
                          if (top3.isNotEmpty)
                            _LeaderboardPodium(
                              top3: top3,
                              apiOrigin: apiOrigin,
                              myStudentId: myStudentId,
                            ),
                          const SizedBox(height: EngrewSpacing.lg),

                          // Ranks #4+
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

  Color _rarityColor(String rarity) => switch (rarity.toUpperCase()) {
    'LEGENDARY' => const Color(0xFFD97706),
    'EPIC' => const Color(0xFF9333EA),
    'RARE' => EngrewColors.teal500,
    _ => EngrewColors.olive500,
  };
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
