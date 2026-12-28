import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/admin_command_repository.dart';
import '../widgets/admin_glass_sheet.dart';

/// Full-parity **Liquid Glass** Reviews, Teacher Surveys & Verified Review Links
/// mirroring `ReviewsAndFeedbackTab.tsx` and `ReviewLinksTab.tsx`.
class AdminReviewsHubScreen extends ConsumerStatefulWidget {
  const AdminReviewsHubScreen({super.key});

  @override
  ConsumerState<AdminReviewsHubScreen> createState() =>
      _AdminReviewsHubScreenState();
}

class _AdminReviewsHubScreenState extends ConsumerState<AdminReviewsHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  static const _lessonsKey = (
    endpoint: ApiEndpoints.feedbackLessons,
    wrapKey: 'feedbacks',
  );
  static const _surveysKey = (
    endpoint: ApiEndpoints.feedbackSurveys,
    wrapKey: 'surveys',
  );
  static const _linksKey = (
    endpoint: ApiEndpoints.reviewLinks,
    wrapKey: 'links',
  );

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _openCreateReviewLinkSheet() {
    final labelCtrl = TextEditingController();
    final targetCtrl = TextEditingController(
      text: 'https://engrew.com/reviews',
    );
    bool creating = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Generate Review Link',
      subtitle: 'Create a tokenized public student review URL',
      icon: Icons.link_rounded,
      accentColor: const Color(0xFFF59E0B),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                labelText: 'Campaign / Student Label',
                hintText: 'e.g. Spring Cohort Feedback',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Redirect Target URL',
              ),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Create & Copy Link',
              icon: Icons.add_link_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: creating,
              onPressed: () async {
                if (targetCtrl.text.trim().isEmpty) return;
                setModalState(() => creating = true);
                try {
                  final created = await ref
                      .read(adminCommandRepositoryProvider)
                      .createReviewLink(
                        targetUrl: targetCtrl.text,
                        label: labelCtrl.text,
                      );
                  ref.invalidate(adminEndpointListProvider(_linksKey));
                  final token = created['token']?.toString();
                  if (token != null && token.isNotEmpty) {
                    final shareUrl = 'https://engrew.com/review/$token';
                    await Clipboard.setData(ClipboardData(text: shareUrl));
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Review link created & copied to clipboard!');
                } on AppFailure catch (e) {
                  setModalState(() => creating = false);
                  _showSnack(e.message);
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
    final theme = Theme.of(context);
    final repo = ref.watch(adminCommandRepositoryProvider);
    final analyticsAsync = ref.watch(adminFeedbackAnalyticsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Reviews & Surveys'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.sm),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: EngrewColors.olive500,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _openCreateReviewLinkSheet,
              icon: const Icon(Icons.add_link_rounded, size: 16),
              label: const Text('New Link'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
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
            child: Column(
              children: [
                // Compact Feedback Analytics Strip
                analyticsAsync.maybeWhen(
                  data: (a) {
                    final avg =
                        a['averageLessonRating'] ??
                        a['avgRating'] ??
                        a['overallRating'];
                    final total = a['totalFeedbacks'] ?? a['totalReviews'] ?? 0;
                    return Padding(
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
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: Color(0xFFF59E0B),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  avg != null ? '$avg ★ Avg' : 'Reviews Hub',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$total Total Feedbacks',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: EngrewColors.mutedText(theme.brightness),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      // 1. Lesson Feedbacks
                      _ReviewListTab(
                        providerKey: _lessonsKey,
                        emptyLabel: 'No lesson reviews yet.',
                        itemBuilder: (m) {
                          final rating = m['qualityRating'] ?? m['rating'] ?? 5;
                          final comment = (m['comments'] ?? '').toString();
                          final student = m['student'] is Map
                              ? (m['student'] as Map)['user']
                              : null;
                          final sName = student is Map
                              ? '${student['firstName'] ?? ''} ${student['lastName'] ?? ''}'
                                    .trim()
                              : 'Student';
                          return _ReviewCard(
                            title: sName.isEmpty ? 'Student' : sName,
                            subtitle: comment.isEmpty
                                ? 'Rated lesson $rating/5 stars'
                                : comment,
                            badge: '$rating ★',
                            onDelete: () async {
                              final ok = await showEngrewGlassConfirmDialog(
                                context: context,
                                title: 'Delete Review?',
                                message: 'Remove this lesson feedback entry?',
                                confirmLabel: 'Delete',
                                cancelLabel: 'Cancel',
                                icon: Icons.delete_rounded,
                                isDestructive: true,
                              );
                              if (ok != true) return;
                              try {
                                await repo.deleteLessonFeedback('${m['id']}');
                                ref.invalidate(
                                  adminEndpointListProvider(_lessonsKey),
                                );
                                _showSnack('Review deleted.');
                              } on AppFailure catch (e) {
                                _showSnack(e.message);
                              }
                            },
                          );
                        },
                      ),

                      // 2. Teacher Surveys
                      _ReviewListTab(
                        providerKey: _surveysKey,
                        emptyLabel: 'No teacher surveys yet.',
                        itemBuilder: (m) {
                          final rating = m['overallRating'] ?? 5;
                          final comment = (m['comments'] ?? '').toString();
                          final teacher = m['teacher'] is Map
                              ? (m['teacher'] as Map)['user']
                              : null;
                          final tName = teacher is Map
                              ? '${teacher['firstName'] ?? ''} ${teacher['lastName'] ?? ''}'
                                    .trim()
                              : 'Teacher';
                          return _ReviewCard(
                            title: tName.isEmpty ? 'Teacher' : tName,
                            subtitle: comment.isEmpty
                                ? 'Overall teacher rating $rating/5'
                                : comment,
                            badge: '$rating ★',
                            onDelete: () async {
                              final ok = await showEngrewGlassConfirmDialog(
                                context: context,
                                title: 'Delete Survey?',
                                message: 'Remove this teacher survey entry?',
                                confirmLabel: 'Delete',
                                cancelLabel: 'Cancel',
                                icon: Icons.delete_rounded,
                                isDestructive: true,
                              );
                              if (ok != true) return;
                              try {
                                await repo.deleteTeacherSurvey('${m['id']}');
                                ref.invalidate(
                                  adminEndpointListProvider(_surveysKey),
                                );
                                _showSnack('Survey deleted.');
                              } on AppFailure catch (e) {
                                _showSnack(e.message);
                              }
                            },
                          );
                        },
                      ),

                      // 3. Verified Review Links
                      _ReviewListTab(
                        providerKey: _linksKey,
                        emptyLabel: 'No verified review links yet.',
                        itemBuilder: (m) {
                          final token = '${m['token'] ?? ''}';
                          final label = (m['label'] ?? '').toString().trim();
                          final subs = m['submissions'] is List
                              ? (m['submissions'] as List).length
                              : (m['usageCount'] ?? 0);
                          final shareUrl = 'https://engrew.com/review/$token';
                          return LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 20,
                            padding: const EdgeInsets.all(EngrewSpacing.md),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.16),
                                  ),
                                  child: const Icon(
                                    Icons.link_rounded,
                                    color: Color(0xFFF59E0B),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        label.isEmpty ? 'Review Link' : label,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      Text(
                                        '$subs submissions · $token',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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
                                IconButton(
                                  tooltip: 'Copy Shareable URL',
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                    color: EngrewColors.teal400,
                                  ),
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: shareUrl),
                                    );
                                    _showSnack('Review URL copied!');
                                  },
                                ),
                                IconButton(
                                  tooltip: 'Delete Link',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Color(0xFFEF4444),
                                    size: 19,
                                  ),
                                  onPressed: () async {
                                    final ok =
                                        await showEngrewGlassConfirmDialog(
                                          context: context,
                                          title: 'Revoke Review Link?',
                                          message: 'Delete this verified review link?',
                                          confirmLabel: 'Delete',
                                          cancelLabel: 'Cancel',
                                          icon: Icons.link_off_rounded,
                                          isDestructive: true,
                                        );
                                    if (ok != true) return;
                                    try {
                                      await repo.deleteReviewLink('${m['id']}');
                                      ref.invalidate(
                                        adminEndpointListProvider(_linksKey),
                                      );
                                      _showSnack('Review link removed.');
                                    } on AppFailure catch (e) {
                                      _showSnack(e.message);
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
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
  }
}

class _ReviewListTab extends ConsumerWidget {
  const _ReviewListTab({
    required this.providerKey,
    required this.emptyLabel,
    required this.itemBuilder,
  });

  final ({String endpoint, String? wrapKey}) providerKey;
  final String emptyLabel;
  final Widget Function(Map<String, dynamic>) itemBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminEndpointListProvider(providerKey));
    return RefreshIndicator(
      onRefresh: () async =>
          ref.invalidate(adminEndpointListProvider(providerKey)),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (items) {
          if (items.isEmpty) {
            return Center(child: Text(emptyLabel));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              132,
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: EngrewSpacing.sm),
            itemBuilder: (_, i) => itemBuilder(items[i]),
          );
        },
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onDelete,
  });

  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 20,
      padding: const EdgeInsets.all(EngrewSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Color(0xFFF59E0B),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: EngrewColors.mutedText(theme.brightness),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFEF4444),
              size: 19,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
