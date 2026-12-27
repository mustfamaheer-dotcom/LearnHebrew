import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../staff_crm/presentation/screens/free_trials_crm_screen.dart';
import '../../data/admin_command_repository.dart';

/// Full-parity **Liquid Glass** Admin Operations Hub (`Ops` tab).
///
/// Covers every website Admin Operations module:
/// - **Bookings & Lessons Manager**
/// - **Teachers & Availability Directory**
/// - **Free Trials CRM**
/// - **Placement Test Submissions**
/// - **Packages & Promo Coupons** (Create / Delete Coupons)
/// - **Content Bank** (Shorts, Games, Homework Templates, Store Items, Level Exams)
/// - **Reviews, Surveys & Review Links**
class AdminOpsScreen extends ConsumerWidget {
  const AdminOpsScreen({super.key});

  void _push(BuildContext context, Widget page) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final modules = [
      (
        title: 'Lesson Bookings',
        subtitle: 'Inspect, manage & cancel live bookings',
        icon: Icons.calendar_month_rounded,
        color: EngrewColors.teal500,
        page: const _AdminBookingsScreen(),
      ),
      (
        title: 'Teachers & Slots',
        subtitle: 'Instructors & open weekly schedules',
        icon: Icons.cast_for_education_rounded,
        color: const Color(0xFF0EA5E9),
        page: const _GenericAdminDirectoryScreen(
          title: 'Teachers & Calendar Slots',
          endpoint: ApiEndpoints.teachers,
          wrapKey: 'teachers',
          emptyLabel: 'No teachers found.',
        ),
      ),
      (
        title: 'Free Trials CRM',
        subtitle: 'Lead pipeline, WhatsApp & conversion',
        icon: Icons.event_available_rounded,
        color: EngrewColors.olive500,
        page: const FreeTrialsCrmScreen(),
      ),
      (
        title: 'Placement Tests',
        subtitle: 'Guest assessment leads & CEFR scores',
        icon: Icons.explore_rounded,
        color: const Color(0xFFA855F7),
        page: const _GenericAdminDirectoryScreen(
          title: 'Placement Submissions',
          endpoint: ApiEndpoints.placementSubmissions,
          wrapKey: 'submissions',
          emptyLabel: 'No placement test submissions yet.',
        ),
      ),
      (
        title: 'Packages & Coupons',
        subtitle: 'Lesson bundles & promo discount codes',
        icon: Icons.local_offer_rounded,
        color: EngrewColors.goldAccent(theme.brightness),
        page: const _AdminPackagesCouponsScreen(),
      ),
      (
        title: 'Content & Learning Bank',
        subtitle: 'Shorts, Games, Homework, Store, Exams',
        icon: Icons.library_books_rounded,
        color: const Color(0xFFEC4899),
        page: const _AdminContentBankScreen(),
      ),
      (
        title: 'Reviews & Surveys',
        subtitle: 'Lesson feedback, teacher surveys & links',
        icon: Icons.star_rate_rounded,
        color: const Color(0xFFF59E0B),
        page: const _AdminReviewsHubScreen(),
      ),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Operations Hub'),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                EngrewSpacing.lg,
                EngrewSpacing.sm,
                EngrewSpacing.lg,
                132,
              ),
              itemCount: modules.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EngrewSpacing.sm),
              itemBuilder: (ctx, i) {
                final m = modules[i];
                return LiquidGlassSurface(
                  forceGlass: true,
                  borderRadius: 22,
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.md,
                      vertical: 8,
                    ),
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: m.color.withValues(alpha: 0.16),
                        border: Border.all(
                          color: m.color.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(m.icon, color: m.color, size: 24),
                    ),
                    title: Text(
                      m.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      m.subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: EngrewColors.mutedText(theme.brightness),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _push(ctx, m.page),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminBookingsScreen extends ConsumerStatefulWidget {
  const _AdminBookingsScreen();

  @override
  ConsumerState<_AdminBookingsScreen> createState() =>
      _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends ConsumerState<_AdminBookingsScreen> {
  String _status = 'ALL';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(adminBookingsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Lesson Bookings'),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                SizedBox(
                  height: 40,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.lg,
                    ),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final s in const [
                        'ALL',
                        'SCHEDULED',
                        'COMPLETED',
                        'CANCELLED',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(s),
                            selected: _status == s,
                            onSelected: (_) => setState(() => _status = s),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(adminBookingsProvider),
                    child: async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text(e.toString())),
                      data: (all) {
                        final list = _status == 'ALL'
                            ? all
                            : all
                                  .where((b) => b.status == _status)
                                  .toList(growable: false);
                        if (list.isEmpty) {
                          return const Center(
                            child: Text('No bookings found.'),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(EngrewSpacing.lg),
                          itemCount: list.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (ctx, i) {
                            final b = list[i];
                            return LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 20,
                              padding: const EdgeInsets.all(EngrewSpacing.md),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${b.studentName} ↔ ${b.teacherName}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${IsraelTime.formatDateShort(b.scheduledAt)} · ${IsraelTime.format12h(b.scheduledAt)} · ${b.durationMinutes}m',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: EngrewColors.mutedText(
                                                  theme.brightness,
                                                ),
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (b.status == 'SCHEDULED')
                                    IconButton(
                                      icon: const Icon(
                                        Icons.cancel_outlined,
                                        color: Color(0xFFEF4444),
                                      ),
                                      onPressed: () async {
                                        final ok =
                                            await showEngrewGlassConfirmDialog(
                                              context: ctx,
                                              title: 'Cancel Booking?',
                                              message:
                                                  'Cancel ${b.studentName}\'s lesson with ${b.teacherName}?',
                                              confirmLabel: 'Cancel Lesson',
                                              cancelLabel: 'Keep',
                                              icon: Icons.event_busy_rounded,
                                              isDestructive: true,
                                            );
                                        if (ok != true) return;
                                        try {
                                          await ref
                                              .read(
                                                adminCommandRepositoryProvider,
                                              )
                                              .cancelBooking(b.id);
                                          ref.invalidate(adminBookingsProvider);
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
                                    )
                                  else
                                    Chip(
                                      label: Text(b.status),
                                      side: BorderSide.none,
                                    ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminPackagesCouponsScreen extends ConsumerStatefulWidget {
  const _AdminPackagesCouponsScreen();

  @override
  ConsumerState<_AdminPackagesCouponsScreen> createState() =>
      _AdminPackagesCouponsScreenState();
}

class _AdminPackagesCouponsScreenState
    extends ConsumerState<_AdminPackagesCouponsScreen> {
  int _rev = 0;

  void _openCreateCouponSheet() {
    final codeCtrl = TextEditingController();
    final pctCtrl = TextEditingController(text: '15');
    showModalBottomSheet<void>(
      context: context,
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
          color: Theme.of(ctx).brightness == Brightness.dark
              ? const Color(0xFF061A22)
              : Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create Promo Coupon',
              style: Theme.of(ctx).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: EngrewSpacing.md),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Coupon Code'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: pctCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Discount %'),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Create Coupon',
              variant: EngrewButtonVariant.accent,
              onPressed: () async {
                final pct = double.tryParse(pctCtrl.text.trim()) ?? 10;
                if (codeCtrl.text.trim().isEmpty) return;
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .createCoupon(code: codeCtrl.text, discountPercent: pct);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  setState(() => _rev++);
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
    final repo = ref.watch(adminCommandRepositoryProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Packages & Coupons'),
          actions: [
            IconButton(
              tooltip: 'New Coupon',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: _openCreateCouponSheet,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Packages'),
              Tab(text: 'Coupons'),
            ],
          ),
        ),
        body: SizedBox.expand(
          child: EngrewAmbientBackdrop(
            child: SafeArea(
              bottom: false,
              child: TabBarView(
                key: ValueKey(_rev),
                children: [
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.packages,
                      wrapKey: 'packages',
                    ),
                    emptyLabel: 'No packages configured.',
                  ),
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.couponsAll,
                      wrapKey: 'coupons',
                    ),
                    emptyLabel: 'No coupons created yet.',
                    onDelete: (id) async {
                      await repo.deleteCoupon(id);
                      setState(() => _rev++);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminContentBankScreen extends ConsumerWidget {
  const _AdminContentBankScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(adminCommandRepositoryProvider);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Content & Learning Bank'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Shorts'),
              Tab(text: 'Games'),
              Tab(text: 'Homework'),
              Tab(text: 'Store'),
              Tab(text: 'Exams'),
            ],
          ),
        ),
        body: SizedBox.expand(
          child: EngrewAmbientBackdrop(
            child: SafeArea(
              bottom: false,
              child: TabBarView(
                children: [
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.shortsAdminAll,
                      wrapKey: 'shorts',
                    ),
                    emptyLabel: 'No shorts uploaded.',
                  ),
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.games,
                      wrapKey: 'games',
                    ),
                    emptyLabel: 'No games configured.',
                  ),
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.homeworkTemplates,
                      wrapKey: 'templates',
                    ),
                    emptyLabel: 'No homework templates.',
                  ),
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(ApiEndpoints.storeItems),
                    emptyLabel: 'No store items.',
                  ),
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.levelExams,
                      wrapKey: 'exams',
                    ),
                    emptyLabel: 'No level exams.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminReviewsHubScreen extends ConsumerWidget {
  const _AdminReviewsHubScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(adminCommandRepositoryProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Reviews & Surveys'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Lessons'),
              Tab(text: 'Teachers'),
              Tab(text: 'Links'),
            ],
          ),
        ),
        body: SizedBox.expand(
          child: EngrewAmbientBackdrop(
            child: SafeArea(
              bottom: false,
              child: TabBarView(
                children: [
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.feedbackLessons,
                      wrapKey: 'feedbacks',
                    ),
                    emptyLabel: 'No lesson reviews yet.',
                  ),
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.feedbackSurveys,
                      wrapKey: 'surveys',
                    ),
                    emptyLabel: 'No teacher surveys yet.',
                  ),
                  _AdminEndpointListView(
                    future: repo.fetchListEndpoint(
                      ApiEndpoints.reviewLinks,
                      wrapKey: 'links',
                    ),
                    emptyLabel: 'No verified review links yet.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GenericAdminDirectoryScreen extends ConsumerWidget {
  const _GenericAdminDirectoryScreen({
    required this.title,
    required this.endpoint,
    this.wrapKey,
    required this.emptyLabel,
  });

  final String title;
  final String endpoint;
  final String? wrapKey;
  final String emptyLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(adminCommandRepositoryProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(backgroundColor: Colors.transparent, title: Text(title)),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: _AdminEndpointListView(
              future: repo.fetchListEndpoint(endpoint, wrapKey: wrapKey),
              emptyLabel: emptyLabel,
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminEndpointListView extends StatelessWidget {
  const _AdminEndpointListView({
    required this.future,
    required this.emptyLabel,
    this.onDelete,
  });

  final Future<List<Map<String, dynamic>>> future;
  final String emptyLabel;
  final Future<void> Function(String id)? onDelete;

  String _pickTitle(Map<String, dynamic> m) {
    if (m['user'] is Map<String, dynamic>) {
      final u = m['user'] as Map<String, dynamic>;
      final n = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
      if (n.isNotEmpty) return n;
    }
    final firstLast = '${m['firstName'] ?? ''} ${m['lastName'] ?? ''}'.trim();
    if (firstLast.isNotEmpty) return firstLast;
    for (final k in const [
      'title',
      'nameEn',
      'name',
      'code',
      'labelEn',
      'email',
    ]) {
      final v = m[k]?.toString().trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return 'Record';
  }

  String _pickSubtitle(Map<String, dynamic> m) {
    final parts = <String>[];
    if (m['email'] != null && '${m['email']}'.isNotEmpty) {
      parts.add('${m['email']}');
    }
    if (m['phone'] != null && '${m['phone']}'.isNotEmpty) {
      parts.add('${m['phone']}');
    }
    if (m['lessonsCount'] != null || m['lessonsTotal'] != null) {
      final cnt = m['lessonsCount'] ?? m['lessonsTotal'];
      parts.add('$cnt lessons');
    }
    if (m['validityDays'] != null) {
      parts.add('${m['validityDays']} days');
    }
    if (m['discountPercent'] != null) {
      parts.add('${m['discountPercent']}% off');
    }
    if (m['gameType'] != null) {
      parts.add('${m['gameType']}'.replaceAll('_', ' '));
    }
    if (m['pointsReward'] != null) {
      parts.add('+${m['pointsReward']} XP');
    }
    if (m['rarity'] != null) {
      parts.add('${m['rarity']}');
    }
    if (m['coinCost'] != null) {
      parts.add('${m['coinCost']} Coins');
    }
    if (m['score'] != null && m['totalQuestions'] != null) {
      parts.add('Score ${m['score']}/${m['totalQuestions']}');
    }
    if (m['qualityRating'] != null) {
      parts.add('${m['qualityRating']} ★');
    }
    if (m['overallRating'] != null) {
      parts.add('${m['overallRating']} ★');
    }
    if (m['comments'] != null && '${m['comments']}'.trim().isNotEmpty) {
      parts.add('${m['comments']}'.trim());
    }
    if (parts.isEmpty && m['description'] != null) {
      parts.add('${m['description']}');
    }
    return parts.join(' · ');
  }

  String? _pickBadge(Map<String, dynamic> m) {
    if (m['price'] != null) {
      final currency = (m['currency'] ?? '\$').toString();
      final prefix = currency == 'USD' ? '\$' : '$currency ';
      return '$prefix${m['price']}';
    }
    if (m['evaluatedLevel'] != null) return '${m['evaluatedLevel']}';
    if (m['levelCode'] != null) return '${m['levelCode']}';
    if (m['level'] is String && (m['level'] as String).isNotEmpty) {
      return m['level'] as String;
    }
    if (m['discountPercent'] != null) return '${m['discountPercent']}%';
    if (m['status'] != null) return '${m['status']}';
    return null;
  }

  IconData _pickIcon(Map<String, dynamic> m) {
    if (m['price'] != null) return Icons.inventory_2_rounded;
    if (m['discountPercent'] != null) return Icons.local_offer_rounded;
    if (m['evaluatedLevel'] != null) return Icons.explore_rounded;
    if (m['videoUrl'] != null) return Icons.play_circle_fill_rounded;
    if (m['gameType'] != null) return Icons.sports_esports_rounded;
    if (m['coinCost'] != null) return Icons.storefront_rounded;
    if (m['qualityRating'] != null || m['overallRating'] != null) {
      return Icons.star_rounded;
    }
    return Icons.article_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text(snap.error.toString()));
        }
        final items = snap.data ?? const [];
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
                    const Icon(
                      Icons.inbox_outlined,
                      size: 42,
                      color: EngrewColors.teal400,
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    Text(
                      emptyLabel,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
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
            132,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: EngrewSpacing.sm),
          itemBuilder: (_, i) {
            final item = items[i];
            final id = item['id']?.toString();
            final badge = _pickBadge(item);
            final subtitle = _pickSubtitle(item);
            return LiquidGlassSurface(
              forceGlass: true,
              borderRadius: 22,
              padding: const EdgeInsets.symmetric(
                horizontal: EngrewSpacing.md,
                vertical: 12,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: EngrewColors.teal500.withValues(alpha: 0.14),
                    ),
                    child: Icon(
                      _pickIcon(item),
                      color: EngrewColors.teal600,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: EngrewSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pickTitle(item),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: EngrewColors.mutedText(theme.brightness),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(EngrewRadii.pill),
                        color: EngrewColors.olive500.withValues(alpha: 0.16),
                        border: Border.all(
                          color: EngrewColors.olive500.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        badge,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFFF6DE96)
                              : EngrewColors.olive700,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                  if (onDelete != null && id != null)
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFEF4444),
                      ),
                      onPressed: () => onDelete!(id),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
