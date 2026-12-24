import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/staff_crm_repository.dart';

/// Free Trials Mobile CRM (`S43`) for Sales, CS, and Admin teams.
class FreeTrialsCrmScreen extends ConsumerWidget {
  const FreeTrialsCrmScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trialsAsync = ref.watch(freeTrialsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navTrials)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(freeTrialsProvider);
          await ref.read(freeTrialsProvider.future);
        },
        child: trialsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text(err.toString())),
          data: (trials) => ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              120,
            ),
            itemCount: trials.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: EngrewSpacing.sm),
            itemBuilder: (ctx, i) {
              final t = trials[i];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(EngrewSpacing.md),
                  leading: CircleAvatar(
                    backgroundColor: EngrewColors.olive500.withValues(
                      alpha: 0.16,
                    ),
                    child: Text(t.targetLanguage.toUpperCase()),
                  ),
                  title: Text(t.studentName),
                  subtitle: Text(
                    '${t.studentPhone} · '
                    '${IsraelTime.formatDateShort(t.scheduledAt)} · ${t.status}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'WhatsApp',
                        icon: const Icon(
                          Icons.chat_rounded,
                          color: EngrewColors.liveLight,
                        ),
                        onPressed: () {
                          final digits = t.studentPhone.replaceAll(
                            RegExp(r'[^0-9]'),
                            '',
                          );
                          if (digits.isNotEmpty) {
                            launchUrl(
                              Uri.parse('https://wa.me/$digits'),
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                      ),
                      if (t.status == 'COMPLETED')
                        FilledButton.tonal(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(staffCrmRepositoryProvider)
                                  .convertTrial(t.id);
                              ref.invalidate(freeTrialsProvider);
                            } on AppFailure catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text(e.message)),
                                );
                              }
                            }
                          },
                          child: const Text('Convert'),
                        )
                      else
                        Chip(label: Text(t.status), side: BorderSide.none),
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
