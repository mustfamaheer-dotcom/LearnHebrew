import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/permission_codes.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/staff_crm_repository.dart';
import '../widgets/crm_sheets.dart';

/// Full-parity **Liquid Glass** Sales Payments Submissions & Packages Catalog
/// screen (`AppRoutes.crmPayments`).
class CrmPaymentsScreen extends ConsumerStatefulWidget {
  const CrmPaymentsScreen({super.key});

  @override
  ConsumerState<CrmPaymentsScreen> createState() => _CrmPaymentsScreenState();
}

class _CrmPaymentsScreenState extends ConsumerState<CrmPaymentsScreen> {
  int _tabIndex = 0; // 0 = Payments, 1 = Packages Catalog
  String _statusFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;
    final canSubmitPayment =
        user != null && (user.role.isAdminTier || user.role == UserRole.sales);

    final paymentsAsync = ref.watch(crmPaymentsProvider);
    final packagesAsync = ref.watch(crmPackagesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navPayments),
        actions: [
          if (canSubmitPayment)
            IconButton(
              tooltip: 'Submit Payment Proof',
              icon: const Icon(Icons.cloud_upload_outlined),
              onPressed: () => showSubmitPaymentSheet(context, ref),
            ),
          IconButton(
            tooltip: 'Profile & Settings',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push(AppRoutes.crmProfile),
          ),
        ],
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                    EngrewSpacing.lg,
                    EngrewSpacing.sm,
                  ),
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        label: Text('Submissions'),
                        icon: Icon(Icons.receipt_long_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text('Packages'),
                        icon: Icon(Icons.layers_outlined, size: 16),
                      ),
                    ],
                    selected: {_tabIndex},
                    onSelectionChanged: (sel) {
                      HapticFeedback.selectionClick();
                      setState(() => _tabIndex = sel.first);
                    },
                  ),
                ),
                if (_tabIndex == 0)
                  SizedBox(
                    height: 38,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: EngrewSpacing.lg,
                      ),
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final st in const [
                          'ALL',
                          'PENDING',
                          'APPROVED',
                          'REJECTED',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(st),
                              selected: _statusFilter == st,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _statusFilter = st);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: EngrewSpacing.xs),
                Expanded(
                  child: _tabIndex == 0
                      ? RefreshIndicator(
                          onRefresh: () async {
                            ref.invalidate(crmPaymentsProvider);
                            await ref.read(crmPaymentsProvider.future);
                          },
                          child: paymentsAsync.when(
                            loading: () => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            error: (err, _) => ListView(
                              padding: const EdgeInsets.all(EngrewSpacing.xl),
                              children: [Center(child: Text(err.toString()))],
                            ),
                            data: (all) {
                              final items = _statusFilter == 'ALL'
                                  ? all
                                  : all
                                        .where(
                                          (p) =>
                                              p.status.toUpperCase() ==
                                              _statusFilter,
                                        )
                                        .toList(growable: false);
                              if (items.isEmpty) {
                                return ListView(
                                  padding: const EdgeInsets.all(
                                    EngrewSpacing.xl,
                                  ),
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
                                            Icons.receipt_long_outlined,
                                            size: 40,
                                            color: EngrewColors.olive500,
                                          ),
                                          const SizedBox(
                                            height: EngrewSpacing.sm,
                                          ),
                                          Text(
                                            'No payment submissions found.',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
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
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: EngrewSpacing.sm),
                                itemBuilder: (_, i) {
                                  final p = items[i];
                                  final badgeColor = switch (p.status
                                      .toUpperCase()) {
                                    'APPROVED' => EngrewColors.liveLight,
                                    'REJECTED' => const Color(0xFFEF4444),
                                    _ => const Color(0xFFF59E0B),
                                  };
                                  return LiquidGlassSurface(
                                    forceGlass: true,
                                    borderRadius: 20,
                                    padding: const EdgeInsets.all(
                                      EngrewSpacing.md,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    p.studentName,
                                                    style: theme
                                                        .textTheme
                                                        .titleSmall
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                  ),
                                                  Text(
                                                    p.studentEmail,
                                                    style: theme
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          color:
                                                              EngrewColors.mutedText(
                                                                theme
                                                                    .brightness,
                                                              ),
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      EngrewRadii.pill,
                                                    ),
                                                color: badgeColor.withValues(
                                                  alpha: 0.16,
                                                ),
                                              ),
                                              child: Text(
                                                p.status,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: badgeColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(
                                          height: EngrewSpacing.xs,
                                        ),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${p.packageName} · ${IsraelTime.formatDateShort(p.createdAt)}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                            if ((p.screenshotUrl ?? '')
                                                .isNotEmpty)
                                              TextButton.icon(
                                                style: TextButton.styleFrom(
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                ),
                                                onPressed: () =>
                                                    showPaymentProofLightbox(
                                                      context,
                                                      ref,
                                                      screenshotUrl:
                                                          p.screenshotUrl!,
                                                      subtitle:
                                                          '${p.studentName} · ${p.packageName}',
                                                    ),
                                                icon: const Icon(
                                                  Icons.visibility_outlined,
                                                  size: 16,
                                                ),
                                                label: const Text('View WebP'),
                                              ),
                                          ],
                                        ),
                                        if ((p.notes ?? '').isNotEmpty)
                                          Text(
                                            p.notes!,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: EngrewColors.mutedText(
                                                    theme.brightness,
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
                        )
                      : RefreshIndicator(
                          onRefresh: () async {
                            ref.invalidate(crmPackagesProvider);
                            await ref.read(crmPackagesProvider.future);
                          },
                          child: packagesAsync.when(
                            loading: () => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            error: (err, _) =>
                                Center(child: Text(err.toString())),
                            data: (packages) => ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                EngrewSpacing.lg,
                                EngrewSpacing.xs,
                                EngrewSpacing.lg,
                                132,
                              ),
                              itemCount: packages.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: EngrewSpacing.sm),
                              itemBuilder: (_, i) {
                                final pkg = packages[i];
                                return LiquidGlassSurface(
                                  forceGlass: true,
                                  borderRadius: 22,
                                  padding: const EdgeInsets.all(
                                    EngrewSpacing.md,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (pkg.isPopular)
                                            Container(
                                              margin: const EdgeInsets.only(
                                                right: 6,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      EngrewRadii.pill,
                                                    ),
                                                color: const Color(0xFFF59E0B)
                                                    .withValues(alpha: 0.2),
                                              ),
                                              child: const Text(
                                                'MOST POPULAR',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFFF59E0B),
                                                ),
                                              ),
                                            ),
                                          if (pkg.onSale)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      EngrewRadii.pill,
                                                    ),
                                                color: const Color(0xFFEF4444)
                                                    .withValues(alpha: 0.2),
                                              ),
                                              child: const Text(
                                                'SALE OFFER',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFFEF4444),
                                                ),
                                              ),
                                            ),
                                          const Spacer(),
                                          if (pkg.onSale &&
                                              pkg.originalPrice != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                right: 6,
                                              ),
                                              child: Text(
                                                '${pkg.currencySymbol}${pkg.originalPrice!.toStringAsFixed(0)}',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      decoration: TextDecoration
                                                          .lineThrough,
                                                      color:
                                                          EngrewColors.mutedText(
                                                            theme.brightness,
                                                          ),
                                                    ),
                                              ),
                                            ),
                                          Text(
                                            '${pkg.currencySymbol}${pkg.price.toStringAsFixed(0)}',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w900,
                                                  color: EngrewColors.olive500,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: EngrewSpacing.xs),
                                      Text(
                                        pkg.name,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      if ((pkg.description ?? '').isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                          ),
                                          child: Text(
                                            pkg.description!,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: EngrewColors.mutedText(
                                                    theme.brightness,
                                                  ),
                                                ),
                                          ),
                                        ),
                                      const SizedBox(height: EngrewSpacing.sm),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${pkg.sessionItemsSummary ?? '${pkg.totalLessons} Lessons'} · ${pkg.validityDays}d validity',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: EngrewColors.teal400,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          if (canSubmitPayment)
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    EngrewColors.teal600,
                                                foregroundColor: Colors.white,
                                                shape: const StadiumBorder(),
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                              onPressed: () =>
                                                  showSubmitPaymentSheet(
                                                    context,
                                                    ref,
                                                    preselectedPackageId:
                                                        pkg.id,
                                                  ),
                                              child: const Text('Select'),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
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
