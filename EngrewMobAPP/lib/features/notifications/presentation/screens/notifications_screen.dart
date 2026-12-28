import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../data/notifications_repository.dart';

/// Displays a sleek **iOS 26 Liquid Glass Dynamic Push Banner** at the top of
/// the screen whenever a real-time notification arrives over SSE.
void showEngrewPushBanner(
  BuildContext context, {
  required String title,
  required String body,
  IconData icon = Icons.notifications_active_rounded,
  Color accentColor = const Color(0xFFF6DE96),
  VoidCallback? onTap,
}) {
  HapticFeedback.mediumImpact();
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _FloatingPushBanner(
      title: title,
      body: body,
      icon: icon,
      accentColor: accentColor,
      onTap: () {
        entry.remove();
        onTap?.call();
      },
      onDismiss: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _FloatingPushBanner extends StatefulWidget {
  const _FloatingPushBanner({
    required this.title,
    required this.body,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    required this.onDismiss,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  State<_FloatingPushBanner> createState() => _FloatingPushBannerState();
}

class _FloatingPushBannerState extends State<_FloatingPushBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        _ctrl.reverse().then((_) => widget.onDismiss());
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.viewPaddingOf(context).top;
    return Positioned(
      top: topPad + 8,
      left: 14,
      right: 14,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack)),
        child: GestureDetector(
          onTap: widget.onTap,
          onVerticalDragUpdate: (d) {
            if ((d.primaryDelta ?? 0) < -4) widget.onDismiss();
          },
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: const Color(0xD90A222C),
                    border: Border.all(
                      color: widget.accentColor.withValues(alpha: 0.48),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.accentColor.withValues(alpha: 0.2),
                        ),
                        child: Icon(
                          widget.icon,
                          color: widget.accentColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// App-bar Notification Bell showing a modern gold unread badge count.
class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread =
        ref.watch(notificationsInboxProvider).value?.unreadCount ?? 0;

    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => context.push(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: const Color(0xFFD4AF37),
        textColor: const Color(0xFF04222D),
        label: Text(
          unread > 99 ? '99+' : '$unread',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10),
        ),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// Modern **iOS 26 Liquid Glass** Notification Center Inbox (`S50`) with:
/// - Category filter pills (`All`, `Unread`, `Rewards`, `Lessons`, `System`)
/// - Smart category-aware glowing icon badges
/// - Relative timestamps (`Just now`, `5m ago`, `2h ago`, `Yesterday`)
/// - Swipe-to-delete + `Read All` + `Clear Read`
/// - Tap-to-mark-read + unread gold glow dot
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  String _filter =
      'ALL'; // ALL | UNREAD | LESSON | HOMEWORK | RECORDING | SYSTEM
  String _search = '';
  SseNotificationClient? _sseClient;
  StreamSubscription<NotificationItem>? _sseSub;
  bool _sseConnected = false;

  @override
  void initState() {
    super.initState();
    _connectSse();
  }

  void _connectSse() {
    final client = SseNotificationClient(ref.read(dioProvider));
    _sseClient = client;
    _sseSub = client.connect().listen(
      (item) {
        if (!mounted) return;
        setState(() => _sseConnected = true);
        ref.invalidate(notificationsInboxProvider);
      },
      onError: (_) {
        if (mounted) setState(() => _sseConnected = false);
      },
      cancelOnError: false,
    );
    setState(() => _sseConnected = true);
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    _sseClient?.disconnect();
    super.dispose();
  }

  bool _matchesCategory(NotificationItem item) {
    final cat = item.category.toUpperCase();
    return switch (_filter) {
      'UNREAD' => !item.isRead,
      'LESSON' => cat == 'LESSON' || cat == 'REMINDER',
      'HOMEWORK' => cat == 'HOMEWORK',
      'RECORDING' => cat == 'RECORDING',
      'SYSTEM' => cat == 'SYSTEM' || cat == 'GAMIFICATION',
      _ => true,
    };
  }

  Future<void> _openActionUrl(NotificationItem item) async {
    final raw = item.actionUrl;
    if (raw == null || raw.isEmpty) return;
    if (!item.isRead) {
      await ref.read(notificationsRepositoryProvider).markRead(item.id);
      ref.invalidate(notificationsInboxProvider);
    }
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      final uri = Uri.tryParse(raw);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  (IconData, Color) _visualFor(NotificationItem item) {
    final raw = '${item.category} ${item.titleEn} ${item.bodyEn}'.toLowerCase();
    if (raw.contains('redeem') || raw.contains('store')) {
      return (Icons.shopping_bag_rounded, const Color(0xFFF6DE96));
    }
    if (raw.contains('coin') || raw.contains('gift')) {
      return (Icons.monetization_on_rounded, const Color(0xFFFBBF24));
    }
    if (raw.contains('zoom') || raw.contains('live')) {
      return (Icons.videocam_rounded, const Color(0xFF38BDF8));
    }
    if (raw.contains('lesson') || raw.contains('book')) {
      return (Icons.calendar_today_rounded, EngrewColors.teal400);
    }
    if (raw.contains('homework') || raw.contains('exam')) {
      return (Icons.assignment_turned_in_rounded, EngrewColors.olive400);
    }
    if (raw.contains('payment') || raw.contains('package')) {
      return (Icons.receipt_long_rounded, EngrewColors.liveLight);
    }
    return (Icons.notifications_active_rounded, const Color(0xFFA78BFA));
  }

  String _relativeTime(DateTime dateTime) {
    final diff = DateTime.now().toUtc().difference(dateTime.toUtc());
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${IsraelTime.formatDateShort(dateTime)} · ${IsraelTime.format12h(dateTime)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider).languageCode;
    final inboxAsync = ref.watch(notificationsInboxProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Notifications'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (val) async {
              try {
                final repo = ref.read(notificationsRepositoryProvider);
                if (val == 'read_all') {
                  await repo.markAllRead();
                } else if (val == 'clear_read') {
                  await repo.clearRead();
                }
                ref.invalidate(notificationsInboxProvider);
                HapticFeedback.selectionClick();
              } on AppFailure catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.message)));
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'read_all',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.done_all_rounded),
                  title: Text('Mark all read'),
                ),
              ),
              PopupMenuItem(
                value: 'clear_read',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.cleaning_services_outlined),
                  title: Text('Clear read'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationsInboxProvider);
              await ref.read(notificationsInboxProvider.future);
            },
            child: inboxAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (inbox) {
                final filtered = inbox.items
                    .where((n) {
                      if (!_matchesCategory(n)) return false;
                      if (_search.trim().isNotEmpty) {
                        final q = _search.toLowerCase();
                        final title = n
                            .localizedTitle(localeCode)
                            .toLowerCase();
                        final body = n.localizedBody(localeCode).toLowerCase();
                        return title.contains(q) || body.contains(q);
                      }
                      return true;
                    })
                    .toList(growable: false);

                return Column(
                  children: [
                    // Search Bar + Live SSE Indicator
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.xs,
                        EngrewSpacing.lg,
                        EngrewSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (v) => setState(() => _search = v),
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              decoration: InputDecoration(
                                hintText: 'Search alerts...',
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                ),
                                isDense: true,
                                filled: true,
                                fillColor: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.white.withValues(alpha: 0.72),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    EngrewRadii.pill,
                                  ),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          if (_sseConnected) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  EngrewRadii.pill,
                                ),
                                color: EngrewColors.liveLight.withValues(
                                  alpha: 0.14,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: EngrewColors.liveLight,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'LIVE',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: EngrewColors.liveLight,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Smart Filter Pills
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.xs,
                        EngrewSpacing.lg,
                        EngrewSpacing.sm,
                      ),
                      child: SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final f in [
                              ('ALL', 'All (${inbox.items.length})'),
                              ('UNREAD', 'Unread (${inbox.unreadCount})'),
                              ('LESSON', 'Lessons'),
                              ('HOMEWORK', 'Homework'),
                              ('RECORDING', 'Recordings'),
                              ('SYSTEM', 'System'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(f.$2),
                                  selected: _filter == f.$1,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    setState(() => _filter = f.$1);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    Expanded(
                      child: filtered.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(EngrewSpacing.xxl),
                              children: [
                                LiquidGlassSurface(
                                  forceGlass: true,
                                  borderRadius: 26,
                                  padding: const EdgeInsets.all(
                                    EngrewSpacing.xxl,
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.notifications_none_rounded,
                                        size: 48,
                                        color: EngrewColors.teal400,
                                      ),
                                      const SizedBox(height: EngrewSpacing.sm),
                                      Text(
                                        _filter == 'UNREAD'
                                            ? 'You\'re all caught up!'
                                            : 'No notifications yet.',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Lesson reminders, rewards, and announcements will appear here.',
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: isDark
                                                  ? Colors.white60
                                                  : EngrewColors.slate600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                EngrewSpacing.lg,
                                EngrewSpacing.xs,
                                EngrewSpacing.lg,
                                64,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: EngrewSpacing.sm),
                              itemBuilder: (ctx, i) {
                                final item = filtered[i];
                                final (icon, color) = _visualFor(item);
                                return Dismissible(
                                  key: ValueKey(item.id),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: AlignmentDirectional.centerEnd,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: EngrewSpacing.xl,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEF4444)
                                          .withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Color(0xFFEF4444),
                                    ),
                                  ),
                                  onDismissed: (_) async {
                                    HapticFeedback.lightImpact();
                                    await ref
                                        .read(notificationsRepositoryProvider)
                                        .deleteNotification(item.id);
                                    ref.invalidate(notificationsInboxProvider);
                                  },
                                  child: GestureDetector(
                                    onTap: item.isRead
                                        ? null
                                        : () async {
                                            HapticFeedback.selectionClick();
                                            await ref
                                                .read(
                                                  notificationsRepositoryProvider,
                                                )
                                                .markRead(item.id);
                                            ref.invalidate(
                                              notificationsInboxProvider,
                                            );
                                          },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(22),
                                        border: !item.isRead
                                            ? Border.all(
                                                color: const Color(0xFFD4AF37)
                                                    .withValues(alpha: 0.5),
                                                width: 1.2,
                                              )
                                            : null,
                                      ),
                                      child: LiquidGlassSurface(
                                        forceGlass: true,
                                        borderRadius: 21,
                                        padding: const EdgeInsets.all(14),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                color: color.withValues(
                                                  alpha: 0.16,
                                                ),
                                                border: Border.all(
                                                  color: color.withValues(
                                                    alpha: 0.35,
                                                  ),
                                                ),
                                              ),
                                              child: Icon(
                                                icon,
                                                color: color,
                                                size: 22,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          item.localizedTitle(
                                                            localeCode,
                                                          ),
                                                          style: theme
                                                              .textTheme
                                                              .titleSmall
                                                              ?.copyWith(
                                                                fontWeight:
                                                                    item.isRead
                                                                    ? FontWeight
                                                                          .w600
                                                                    : FontWeight
                                                                          .w800,
                                                              ),
                                                        ),
                                                      ),
                                                      if (item.isUrgent)
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 6,
                                                                vertical: 2,
                                                              ),
                                                          margin:
                                                              const EdgeInsets.only(
                                                                left: 6,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  8,
                                                                ),
                                                            color: const Color(
                                                              0xFFF59E0B,
                                                            ),
                                                          ),
                                                          child: const Text(
                                                            'URGENT',
                                                            style: TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 9,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                            ),
                                                          ),
                                                        ),
                                                      if (!item.isRead)
                                                        Container(
                                                          width: 8,
                                                          height: 8,
                                                          margin:
                                                              const EdgeInsets.only(
                                                                left: 6,
                                                              ),
                                                          decoration:
                                                              const BoxDecoration(
                                                                shape: BoxShape
                                                                    .circle,
                                                                color: Color(
                                                                  0xFFF6DE96,
                                                                ),
                                                              ),
                                                        ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    item.localizedBody(
                                                      localeCode,
                                                    ),
                                                    style: theme
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color: isDark
                                                              ? Colors.white
                                                                    .withValues(
                                                                      alpha:
                                                                          0.76,
                                                                    )
                                                              : EngrewColors
                                                                    .slate600,
                                                          height: 1.35,
                                                        ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          _relativeTime(
                                                            item.createdAt,
                                                          ),
                                                          style: theme
                                                              .textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                                color: isDark
                                                                    ? Colors
                                                                          .white
                                                                          .withValues(
                                                                            alpha:
                                                                                0.48,
                                                                          )
                                                                    : EngrewColors
                                                                          .slate400,
                                                              ),
                                                        ),
                                                      ),
                                                      if ((item.actionUrl ?? '')
                                                          .startsWith('http'))
                                                        FilledButton.tonalIcon(
                                                          style: FilledButton.styleFrom(
                                                            visualDensity:
                                                                VisualDensity
                                                                    .compact,
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      10,
                                                                ),
                                                          ),
                                                          onPressed: () =>
                                                              _openActionUrl(
                                                                item,
                                                              ),
                                                          icon: Icon(
                                                            item.actionUrl!
                                                                    .contains(
                                                                      'zoom.us',
                                                                    )
                                                                ? Icons
                                                                      .videocam_rounded
                                                                : Icons
                                                                      .open_in_new_rounded,
                                                            size: 14,
                                                          ),
                                                          label: Text(
                                                            item.actionUrl!
                                                                    .contains(
                                                                      'zoom.us',
                                                                    )
                                                                ? 'Join Zoom'
                                                                : 'Open Link',
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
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
