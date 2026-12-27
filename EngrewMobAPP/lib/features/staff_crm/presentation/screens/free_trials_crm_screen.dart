import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../data/staff_crm_repository.dart';

/// Modern **Liquid Glass** Free Trials Mobile CRM (`S43`) for Sales, CS,
/// and Admin teams with live search, status filters, WhatsApp contact,
/// and one-tap trial-to-student conversion.
class FreeTrialsCrmScreen extends ConsumerStatefulWidget {
  const FreeTrialsCrmScreen({super.key});

  @override
  ConsumerState<FreeTrialsCrmScreen> createState() =>
      _FreeTrialsCrmScreenState();
}

class _FreeTrialsCrmScreenState extends ConsumerState<FreeTrialsCrmScreen> {
  String _statusFilter = 'ALL';
  String _search = '';

  Color _statusColor(String status) => switch (status.toUpperCase()) {
    'COMPLETED' => EngrewColors.liveLight,
    'CONVERTED' => EngrewColors.teal400,
    'CANCELLED' || 'NO_SHOW' => const Color(0xFFEF4444),
    _ => const Color(0xFFF59E0B),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final trialsAsync = ref.watch(freeTrialsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navTrials),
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
                    EngrewSpacing.xs,
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    decoration: InputDecoration(
                      hintText: 'Search trial leads by name or phone...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(EngrewRadii.pill),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.lg,
                    ),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final s in const [
                        ('ALL', 'All'),
                        ('SCHEDULED', 'Scheduled'),
                        ('COMPLETED', 'Completed'),
                        ('CONVERTED', 'Converted'),
                        ('CANCELLED', 'Cancelled'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(s.$2),
                            selected: _statusFilter == s.$1,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _statusFilter = s.$1);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: EngrewSpacing.xs),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(freeTrialsProvider);
                      await ref.read(freeTrialsProvider.future);
                    },
                    child: trialsAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text(err.toString())),
                      data: (all) {
                        final trials = all
                            .where((t) {
                              if (_statusFilter != 'ALL' &&
                                  t.status.toUpperCase() != _statusFilter) {
                                return false;
                              }
                              if (_search.trim().isNotEmpty) {
                                final q = _search.toLowerCase();
                                return t.studentName.toLowerCase().contains(
                                      q,
                                    ) ||
                                    t.studentPhone.toLowerCase().contains(q);
                              }
                              return true;
                            })
                            .toList(growable: false);

                        if (trials.isEmpty) {
                          return ListView(
                            padding: const EdgeInsets.all(EngrewSpacing.xl),
                            children: [
                              LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 26,
                                padding: const EdgeInsets.all(
                                  EngrewSpacing.xxl,
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 58,
                                      height: 58,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: EngrewColors.olive500.withValues(
                                          alpha: 0.16,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.event_available_outlined,
                                        color: EngrewColors.olive500,
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(height: EngrewSpacing.md),
                                    Text(
                                      'No free trial leads yet.',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Incoming trial bookings from the website will appear here automatically.',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: EngrewColors.mutedText(
                                              theme.brightness,
                                            ),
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
                          itemCount: trials.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (ctx, i) {
                            final t = trials[i];
                            final badgeColor = _statusColor(t.status);
                            return LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 22,
                              padding: const EdgeInsets.all(EngrewSpacing.md),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: EngrewColors.olive500.withValues(
                                        alpha: 0.16,
                                      ),
                                    ),
                                    child: Text(
                                      t.targetLanguage.toUpperCase(),
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            color: EngrewColors.olive600,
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
                                          t.studentName,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${t.studentPhone} · ${IsraelTime.formatDateShort(t.scheduledAt)}',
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
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: EngrewColors.olive500,
                                        foregroundColor: Colors.white,
                                        shape: const StadiumBorder(),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () async {
                                        try {
                                          await ref
                                              .read(staffCrmRepositoryProvider)
                                              .convertTrial(t.id);
                                          ref.invalidate(freeTrialsProvider);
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
                                      child: const Text('Convert'),
                                    )
                                  else
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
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
                                        t.status,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: badgeColor,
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
