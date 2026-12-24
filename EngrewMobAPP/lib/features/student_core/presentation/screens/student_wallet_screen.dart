import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/student_core_providers.dart';

/// Session Wallet & Unified Transaction Ledger (`S29`).
class StudentWalletScreen extends ConsumerWidget {
  const StudentWalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final walletAsync = ref.watch(studentWalletProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.walletTitle)),
      body: walletAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (wallet) => ListView(
          padding: const EdgeInsets.all(EngrewSpacing.lg),
          children: [
            Row(
              children: [
                Expanded(
                  child: _SummaryStat(
                    label: l10n.walletSummaryDeposited,
                    value: '${wallet.deposited}',
                    color: EngrewColors.liveLight,
                  ),
                ),
                const SizedBox(width: EngrewSpacing.sm),
                Expanded(
                  child: _SummaryStat(
                    label: l10n.walletSummarySpent,
                    value: '${wallet.spent}',
                    color: EngrewColors.teal600,
                  ),
                ),
                const SizedBox(width: EngrewSpacing.sm),
                Expanded(
                  child: _SummaryStat(
                    label: l10n.walletSummaryRefunded,
                    value: '${wallet.refunded}',
                    color: EngrewColors.olive500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.xl),
            if (wallet.transactions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(EngrewSpacing.xl),
                  child: Text(
                    l10n.transactionsEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              for (final tx in wallet.transactions)
                Padding(
                  padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        tx.isCredit
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        color: tx.isCredit
                            ? EngrewColors.liveLight
                            : EngrewColors.teal600,
                      ),
                      title: Text(tx.title, style: theme.textTheme.titleMedium),
                      subtitle: Text(
                        IsraelTime.formatDateShort(tx.createdAt),
                        style: theme.textTheme.labelSmall,
                      ),
                      trailing: Text(
                        tx.deltaLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: tx.isCredit
                              ? EngrewColors.liveLight
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(EngrewSpacing.md),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(color: color),
            ),
            Text(label, style: theme.textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
