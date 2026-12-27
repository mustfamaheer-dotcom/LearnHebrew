import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../data/admin_command_repository.dart';

/// Modern **iOS 26 Liquid Glass** Admin Executive Command Center (`S46`).
class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final overviewAsync = ref.watch(adminOverviewProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navOverview),
        actions: const [
          NotificationBellButton(),
          SizedBox(width: EngrewSpacing.xs),
        ],
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(adminOverviewProvider);
                await ref.read(adminOverviewProvider.future);
              },
              child: overviewAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => ListView(
                  padding: const EdgeInsets.all(EngrewSpacing.xl),
                  children: [Text(err.toString())],
                ),
                data: (kpi) => ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.sm,
                    EngrewSpacing.lg,
                    132,
                  ),
                  children: [
                    // Hero Revenue Glass Card
                    Container(
                      padding: const EdgeInsets.all(1.4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFF6DE96),
                            Color(0xFFD4AF37),
                            EngrewColors.teal500,
                          ],
                        ),
                      ),
                      child: LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 27,
                        padding: const EdgeInsets.all(EngrewSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        color: const Color(0xFFD4AF37)
                                            .withValues(alpha: 0.18),
                                      ),
                                      child: Icon(
                                        Icons.account_balance_wallet_rounded,
                                        color: EngrewColors.goldText(
                                          theme.brightness,
                                        ),
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Total Revenue',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: EngrewColors.mutedText(
                                              theme.brightness,
                                            ),
                                          ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    color: EngrewColors.liveLight.withValues(
                                      alpha: 0.16,
                                    ),
                                    border: Border.all(
                                      color: EngrewColors.liveLight.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.trending_up_rounded,
                                        size: 14,
                                        color: EngrewColors.liveLight,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '+${kpi.revenueGrowth}%',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: EngrewColors.liveLight,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: EngrewSpacing.md),
                            Text(
                              '₪${kpi.totalRevenue}',
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.8,
                                color: isDark
                                    ? Colors.white
                                    : EngrewColors.teal950,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Month to Date: ₪${kpi.revenueMtd} · ${kpi.activeStudents} active subscriptions',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: EngrewColors.mutedText(theme.brightness),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.lg),

                    // Section: Lessons Overview
                    Text(
                      'Lessons & Operations',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: EngrewSpacing.sm,
                      mainAxisSpacing: EngrewSpacing.sm,
                      childAspectRatio: 1.48,
                      children: [
                        _KpiGlassTile(
                          label: 'Total Lessons',
                          value: '${kpi.totalLessons}',
                          icon: Icons.school_rounded,
                          color: EngrewColors.teal500,
                        ),
                        _KpiGlassTile(
                          label: 'Scheduled',
                          value: '${kpi.scheduledLessons}',
                          icon: Icons.event_available_rounded,
                          color: const Color(0xFF0EA5E9),
                        ),
                        _KpiGlassTile(
                          label: 'Completed',
                          value: '${kpi.completedLessons}',
                          icon: Icons.check_circle_rounded,
                          color: EngrewColors.liveLight,
                        ),
                        _KpiGlassTile(
                          label: 'Cancelled',
                          value: '${kpi.cancelledLessons}',
                          icon: Icons.event_busy_rounded,
                          color: const Color(0xFFEF4444),
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.lg),

                    // Section: Academy Health & Community
                    Text(
                      'Academy Health',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: EngrewSpacing.sm,
                      mainAxisSpacing: EngrewSpacing.sm,
                      childAspectRatio: 1.48,
                      children: [
                        _KpiGlassTile(
                          label: 'Active Students',
                          value: '${kpi.activeStudents}',
                          subtitle: '${kpi.totalStudents} total',
                          icon: Icons.groups_rounded,
                          color: EngrewColors.olive500,
                        ),
                        _KpiGlassTile(
                          label: 'Teachers',
                          value: '${kpi.totalTeachers}',
                          subtitle: '${kpi.totalStudentSessions} credits',
                          icon: Icons.cast_for_education_rounded,
                          color: const Color(0xFFA855F7),
                        ),
                        _KpiGlassTile(
                          label: 'Satisfaction',
                          value: kpi.avgSatisfaction > 0
                              ? '${kpi.avgSatisfaction.toStringAsFixed(1)} ★'
                              : '—',
                          subtitle: '${kpi.totalVerifiedReviews} reviews',
                          icon: Icons.star_rounded,
                          color: EngrewColors.goldAccent(theme.brightness),
                        ),
                        _KpiGlassTile(
                          label: 'Homework Rate',
                          value: '${kpi.homeworkCompletionRate.round()}%',
                          subtitle:
                              '${kpi.lessonUtilization.round()}% utilization',
                          icon: Icons.assignment_turned_in_rounded,
                          color: EngrewColors.teal400,
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.lg),

                    // Quick Command Shortcuts
                    Text(
                      'Quick Command',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    SizedBox(
                      height: 86,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _AdminQuickChip(
                            icon: Icons.verified_rounded,
                            label: 'Approvals',
                            color: EngrewColors.liveLight,
                            onTap: () => context.go(AppRoutes.adminApprovals),
                          ),
                          const SizedBox(width: EngrewSpacing.sm),
                          _AdminQuickChip(
                            icon: Icons.manage_accounts_rounded,
                            label: 'Users CRM',
                            color: EngrewColors.teal400,
                            onTap: () => context.go(AppRoutes.adminUsers),
                          ),
                          const SizedBox(width: EngrewSpacing.sm),
                          _AdminQuickChip(
                            icon: Icons.tune_rounded,
                            label: 'Operations',
                            color: EngrewColors.olive500,
                            onTap: () => context.go(AppRoutes.adminOps),
                          ),
                          const SizedBox(width: EngrewSpacing.sm),
                          _AdminQuickChip(
                            icon: Icons.admin_panel_settings_rounded,
                            label: 'System',
                            color: EngrewColors.goldAccent(theme.brightness),
                            onTap: () => context.go(AppRoutes.adminSystem),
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
    );
  }
}

class _KpiGlassTile extends StatelessWidget {
  const _KpiGlassTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: color.withValues(alpha: 0.16),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              if (subtitle != null)
                Flexible(
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: EngrewColors.mutedText(theme.brightness),
                      fontSize: 10.5,
                    ),
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: EngrewColors.mutedText(theme.brightness),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminQuickChip extends StatelessWidget {
  const _AdminQuickChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 96,
        child: LiquidGlassSurface(
          forceGlass: true,
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modern **Liquid Glass** Admin Payment Proof Approval Queue (`S47`) with
/// status filter bar, pinch-to-zoom proof viewer, and glass reject reason dialog.
class AdminApprovalsScreen extends ConsumerStatefulWidget {
  const AdminApprovalsScreen({super.key});

  @override
  ConsumerState<AdminApprovalsScreen> createState() =>
      _AdminApprovalsScreenState();
}

class _AdminApprovalsScreenState extends ConsumerState<AdminApprovalsScreen> {
  String _statusFilter = 'PENDING';

  Future<void> _rejectWithReason(PaymentReviewItem p) async {
    final reasonCtrl = TextEditingController();
    final reason = await showEngrewGlassDialog<String>(
      context: context,
      title: 'Reject Payment?',
      message: 'Provide a reason for rejecting ${p.studentName}\'s proof.',
      icon: Icons.cancel_outlined,
      isDestructive: true,
      cancelLabel: 'Cancel',
      confirmLabel: 'Reject',
      content: TextField(
        controller: reasonCtrl,
        decoration: const InputDecoration(
          hintText: 'Reason (e.g. blurry slip)',
        ),
      ),
      onConfirm: (ctx) => Navigator.of(ctx).pop(
        reasonCtrl.text.trim().isEmpty
            ? 'Invalid payment proof'
            : reasonCtrl.text.trim(),
      ),
    );
    reasonCtrl.dispose();
    if (reason == null || !mounted) return;
    try {
      await ref
          .read(adminCommandRepositoryProvider)
          .rejectPayment(p.id, reason: reason);
      ref.invalidate(adminPaymentsProvider);
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final paymentsAsync = ref.watch(adminPaymentsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navApprovals),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // 4-Column Frosted Status Filter
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                    EngrewSpacing.lg,
                    EngrewSpacing.sm,
                  ),
                  child: LiquidGlassSurface(
                    forceGlass: true,
                    borderRadius: EngrewRadii.pill,
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        for (final f in const [
                          ('PENDING', 'Pending'),
                          ('APPROVED', 'Approved'),
                          ('REJECTED', 'Rejected'),
                          ('ALL', 'All'),
                        ])
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => _statusFilter = f.$1),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    EngrewRadii.pill,
                                  ),
                                  color: _statusFilter == f.$1
                                      ? (theme.brightness == Brightness.dark
                                            ? EngrewColors.olive500
                                            : EngrewColors.teal800)
                                      : Colors.transparent,
                                ),
                                child: Text(
                                  f.$2,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: _statusFilter == f.$1
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: _statusFilter == f.$1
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

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(adminPaymentsProvider);
                      await ref.read(adminPaymentsProvider.future);
                    },
                    child: paymentsAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text(err.toString())),
                      data: (all) {
                        final payments = _statusFilter == 'ALL'
                            ? all
                            : all
                                  .where(
                                    (p) =>
                                        p.status.toUpperCase() == _statusFilter,
                                  )
                                  .toList(growable: false);

                        if (payments.isEmpty) {
                          return ListView(
                            padding: const EdgeInsets.all(EngrewSpacing.xl),
                            children: [
                              LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 24,
                                padding: const EdgeInsets.all(
                                  EngrewSpacing.xxl,
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.verified_outlined,
                                      size: 44,
                                      color: EngrewColors.teal400,
                                    ),
                                    const SizedBox(height: EngrewSpacing.sm),
                                    Text(
                                      'No ${_statusFilter.toLowerCase()} payments.',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.xs,
                            EngrewSpacing.lg,
                            132,
                          ),
                          itemCount: payments.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (ctx, i) {
                            final p = payments[i];
                            final badgeColor = switch (p.status.toUpperCase()) {
                              'APPROVED' => EngrewColors.liveLight,
                              'REJECTED' => const Color(0xFFEF4444),
                              _ => const Color(0xFFF59E0B),
                            };
                            return LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 22,
                              padding: const EdgeInsets.all(EngrewSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => showDialog<void>(
                                          context: ctx,
                                          builder: (_) => Dialog(
                                            child: InteractiveViewer(
                                              child: EngrewAdaptiveImage(
                                                src: p.screenshotUrl,
                                                size: 320,
                                                apiOrigin: apiOrigin,
                                                fallbackName: p.studentName,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                          ),
                                        ),
                                        child: EngrewAdaptiveImage(
                                          src: p.screenshotUrl,
                                          size: 54,
                                          apiOrigin: apiOrigin,
                                          fallbackName: p.studentName,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: EngrewSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.studentName,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            Text(
                                              '${p.packageName} · ${IsraelTime.formatDateShort(p.createdAt)}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color:
                                                        EngrewColors.mutedText(
                                                          theme.brightness,
                                                        ),
                                                  ),
                                            ),
                                            if (p.amount != null)
                                              Text(
                                                '${p.currency ?? 'USD'} ${p.amount!.round()}',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color:
                                                          EngrewColors.goldText(
                                                            theme.brightness,
                                                          ),
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            EngrewRadii.pill,
                                          ),
                                          color: badgeColor.withValues(
                                            alpha: 0.16,
                                          ),
                                        ),
                                        child: Text(
                                          p.status,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: badgeColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (p.status == 'PENDING') ...[
                                    const SizedBox(height: EngrewSpacing.md),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(
                                              0xFFEF4444,
                                            ),
                                            side: const BorderSide(
                                              color: Color(0xFFEF4444),
                                            ),
                                            shape: const StadiumBorder(),
                                          ),
                                          onPressed: () => _rejectWithReason(p),
                                          child: const Text('Reject'),
                                        ),
                                        const SizedBox(width: EngrewSpacing.sm),
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                EngrewColors.olive500,
                                            foregroundColor: Colors.white,
                                            shape: const StadiumBorder(),
                                          ),
                                          onPressed: () async {
                                            try {
                                              await ref
                                                  .read(
                                                    adminCommandRepositoryProvider,
                                                  )
                                                  .approvePayment(p.id);
                                              ref.invalidate(
                                                adminPaymentsProvider,
                                              );
                                              ref.invalidate(
                                                adminOverviewProvider,
                                              );
                                              HapticFeedback.mediumImpact();
                                            } on AppFailure catch (e) {
                                              if (ctx.mounted) {
                                                ScaffoldMessenger.of(
                                                  ctx,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(e.message),
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                          icon: const Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Approve'),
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
