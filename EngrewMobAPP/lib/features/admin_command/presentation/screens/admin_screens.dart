import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../data/admin_command_repository.dart';

/// Admin Executive KPIs (`S46`).
class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final overviewAsync = ref.watch(adminOverviewProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navOverview)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminOverviewProvider);
          await ref.read(adminOverviewProvider.future);
        },
        child: overviewAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
          data: (overview) => GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              120,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: EngrewSpacing.sm,
              mainAxisSpacing: EngrewSpacing.sm,
              childAspectRatio: 1.45,
            ),
            itemCount: overview.entries.length,
            itemBuilder: (_, i) {
              final entry = overview.entries[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(EngrewSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        entry.value,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: EngrewColors.teal700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.key,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Admin Payment Proof Approval Queue (`S47`) with pinch-to-zoom preview.
class AdminApprovalsScreen extends ConsumerWidget {
  const AdminApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final paymentsAsync = ref.watch(adminPaymentsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navApprovals)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminPaymentsProvider);
          await ref.read(adminPaymentsProvider.future);
        },
        child: paymentsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
          data: (payments) => ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              120,
            ),
            itemCount: payments.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: EngrewSpacing.sm),
            itemBuilder: (ctx, i) {
              final p = payments[i];
              return Card(
                child: Padding(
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
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            child: EngrewAdaptiveImage(
                              src: p.screenshotUrl,
                              size: 52,
                              apiOrigin: apiOrigin,
                              fallbackName: p.studentName,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          const SizedBox(width: EngrewSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.studentName,
                                  style: Theme.of(ctx).textTheme.titleMedium,
                                ),
                                Text(
                                  '${p.packageName} · ${IsraelTime.formatDateShort(p.createdAt)}',
                                  style: Theme.of(ctx).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          Chip(label: Text(p.status), side: BorderSide.none),
                        ],
                      ),
                      if (p.status == 'PENDING') ...[
                        const SizedBox(height: EngrewSpacing.md),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(adminCommandRepositoryProvider)
                                      .rejectPayment(p.id);
                                  ref.invalidate(adminPaymentsProvider);
                                } on AppFailure catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    );
                                  }
                                }
                              },
                              child: const Text('Reject'),
                            ),
                            const SizedBox(width: EngrewSpacing.sm),
                            FilledButton(
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(adminCommandRepositoryProvider)
                                      .approvePayment(p.id);
                                  ref.invalidate(adminPaymentsProvider);
                                  ref.invalidate(adminOverviewProvider);
                                } on AppFailure catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    );
                                  }
                                }
                              },
                              child: const Text('Approve'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
