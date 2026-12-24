import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../data/student_extras_repository.dart';

/// Certificates of Completion Gallery (`GET /students/:id/certificates`).
class StudentCertificatesScreen extends ConsumerWidget {
  const StudentCertificatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(studentCertificatesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('My Certificates'),
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(studentCertificatesProvider),
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (certs) => ListView(
                padding: const EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  EngrewSpacing.sm,
                  EngrewSpacing.lg,
                  64,
                ),
                children: [
                  if (certs.isEmpty)
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(EngrewSpacing.xxl),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.workspace_premium_outlined,
                            size: 48,
                            color: Color(0xFFD4AF37),
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          Text(
                            'No certificates issued yet.',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Complete a CEFR level exam to earn your official Engrew certificate.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    )
                  else
                    for (final cert in certs)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EngrewSpacing.md,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFF6DE96),
                                Color(0xFFD4AF37),
                                EngrewColors.teal500,
                              ],
                            ),
                          ),
                          child: LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 23,
                            padding: const EdgeInsets.all(EngrewSpacing.lg),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.workspace_premium_rounded,
                                  size: 44,
                                  color: Color(0xFFF6DE96),
                                ),
                                const SizedBox(width: EngrewSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cert.title,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Level ${cert.levelCode} · Issued ${IsraelTime.formatDateShort(cert.issuedAt)}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: const Color(0xFFF6DE96),
                                            ),
                                      ),
                                      if ((cert.certificateNumber ?? '')
                                          .isNotEmpty)
                                        Text(
                                          'Ref: ${cert.certificateNumber}',
                                          style: theme.textTheme.labelSmall,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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
