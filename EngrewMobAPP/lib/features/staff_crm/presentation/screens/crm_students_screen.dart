import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/permission_codes.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/staff_crm_repository.dart';
import '../widgets/crm_sheets.dart';

/// Full-parity **Liquid Glass** Student CRM Directory (`AppRoutes.crmStudents`)
/// replacing `PhasePlaceholderScreen`.
///
/// Supports live search, quota/expiry/family filters, Add Student, Assign
/// Package, Submit Payment Proof, Book Lesson on behalf of student, Bonus
/// Lesson grant, and Student Profile + Family details management.
class CrmStudentsScreen extends ConsumerStatefulWidget {
  const CrmStudentsScreen({super.key});

  @override
  ConsumerState<CrmStudentsScreen> createState() => _CrmStudentsScreenState();
}

class _CrmStudentsScreenState extends ConsumerState<CrmStudentsScreen> {
  String _search = '';
  String _filter = 'ALL'; // ALL, ACTIVE_QUOTA, EXPIRING, NO_QUOTA, FAMILY

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;

    final canCreateStudent =
        user != null &&
        (user.role.isAdminTier ||
            user.role == UserRole.sales ||
            user.hasPermission(PermissionCodes.usersCreate));
    final canAssignPackage =
        user != null && (user.role.isAdminTier || user.role == UserRole.sales);
    final canSubmitPayment =
        user != null && (user.role.isAdminTier || user.role == UserRole.sales);
    final canEditProfile =
        user != null &&
        (user.role.isAdminTier ||
            user.role == UserRole.sales ||
            user.hasPermission(PermissionCodes.usersEdit));

    final studentsAsync = ref.watch(crmStudentsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navStudents),
        actions: [
          if (canCreateStudent)
            IconButton(
              tooltip: 'Register New Student',
              icon: const Icon(Icons.person_add_alt_1_rounded),
              onPressed: () => showCreateStudentSheet(context, ref),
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
                    EngrewSpacing.xs,
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    decoration: InputDecoration(
                      hintText: 'Search students by name, email, phone...',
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
                      for (final f in const [
                        ('ALL', 'All'),
                        ('ACTIVE_QUOTA', 'Active Balance'),
                        ('EXPIRING', 'Expiring <7d'),
                        ('NO_QUOTA', '0 Sessions'),
                        ('FAMILY', 'Family'),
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
                const SizedBox(height: EngrewSpacing.xs),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(crmStudentsProvider);
                      await ref.read(crmStudentsProvider.future);
                    },
                    child: studentsAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (err, _) => ListView(
                        padding: const EdgeInsets.all(EngrewSpacing.xl),
                        children: [Center(child: Text(err.toString()))],
                      ),
                      data: (all) {
                        final filtered = all
                            .where((s) {
                              if (_filter == 'ACTIVE_QUOTA' &&
                                  s.totalRemainingSessions <= 0) {
                                return false;
                              }
                              if (_filter == 'EXPIRING' &&
                                  !s.hasExpiringBalance) {
                                return false;
                              }
                              if (_filter == 'NO_QUOTA' &&
                                  s.totalRemainingSessions > 0) {
                                return false;
                              }
                              if (_filter == 'FAMILY' && !s.hasFamily) {
                                return false;
                              }
                              if (_search.trim().isNotEmpty) {
                                final q = _search.toLowerCase();
                                return s.fullName.toLowerCase().contains(q) ||
                                    s.email.toLowerCase().contains(q) ||
                                    (s.phone ?? '').toLowerCase().contains(q);
                              }
                              return true;
                            })
                            .toList(growable: false);

                        if (filtered.isEmpty) {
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
                                      Icons.groups_outlined,
                                      size: 40,
                                      color: EngrewColors.olive500,
                                    ),
                                    const SizedBox(height: EngrewSpacing.sm),
                                    Text(
                                      'No matching students found.',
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
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (_, i) {
                            final s = filtered[i];
                            final expiry = s.nearestExpiry;
                            return GestureDetector(
                              onTap: () => showStudentDetailSheet(
                                context,
                                ref,
                                student: s,
                                canAssignPackage: canAssignPackage,
                                canSubmitPayment: canSubmitPayment,
                                canEditProfile: canEditProfile,
                              ),
                              child: LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 22,
                                padding: const EdgeInsets.all(EngrewSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        EngrewAdaptiveImage(
                                          src: s.avatarUrl,
                                          size: 44,
                                          apiOrigin: apiOrigin,
                                          fallbackName: s.fullName,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        const SizedBox(width: EngrewSpacing.sm),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      s.fullName,
                                                      style: theme
                                                          .textTheme
                                                          .titleSmall
                                                          ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if (s.hasFamily)
                                                    const Padding(
                                                      padding: EdgeInsets.only(
                                                        left: 6,
                                                      ),
                                                      child: Icon(
                                                        Icons
                                                            .family_restroom_rounded,
                                                        size: 16,
                                                        color: EngrewColors
                                                            .teal400,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              Text(
                                                '${s.email}${s.phone != null && s.phone!.isNotEmpty ? ' · ${s.phone}' : ''}',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color:
                                                          EngrewColors.mutedText(
                                                            theme.brightness,
                                                          ),
                                                    ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        if ((s.levelLabel ?? '').isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    EngrewRadii.pill,
                                                  ),
                                              color: const Color(0xFF3B82F6)
                                                  .withValues(alpha: 0.16),
                                            ),
                                            child: Text(
                                              s.levelCode ?? s.levelLabel!,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF3B82F6),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: EngrewSpacing.xs),
                                    Text(
                                      'Native: ${s.nativeLanguageLabel ?? 'English'} · Learning: ${s.learningLanguageLabel ?? 'Hebrew'}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: EngrewColors.mutedText(
                                              theme.brightness,
                                            ),
                                          ),
                                    ),
                                    const SizedBox(height: EngrewSpacing.xs),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        if (s.sessionBalances.isEmpty)
                                          Text(
                                            '0 sessions',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontStyle: FontStyle.italic,
                                                  color: EngrewColors.mutedText(
                                                    theme.brightness,
                                                  ),
                                                ),
                                          )
                                        else
                                          for (final b in s.sessionBalances)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                color:
                                                    (b.balance > 0
                                                            ? EngrewColors
                                                                  .liveLight
                                                            : EngrewColors
                                                                  .slate600)
                                                        .withValues(
                                                          alpha: 0.14,
                                                        ),
                                              ),
                                              child: Text(
                                                '${b.balance}x ${b.durationMinutes}m',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: b.balance > 0
                                                      ? EngrewColors.liveLight
                                                      : EngrewColors.mutedText(
                                                          theme.brightness,
                                                        ),
                                                ),
                                              ),
                                            ),
                                        if (expiry != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              color:
                                                  (s.hasExpiringBalance
                                                          ? const Color(
                                                              0xFFF59E0B,
                                                            )
                                                          : EngrewColors
                                                                .slate600)
                                                      .withValues(alpha: 0.16),
                                            ),
                                            child: Text(
                                              'Exp ${IsraelTime.formatDateShort(expiry)}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: s.hasExpiringBalance
                                                    ? const Color(0xFFF59E0B)
                                                    : EngrewColors.mutedText(
                                                        theme.brightness,
                                                      ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: EngrewSpacing.xs),
                                    Row(
                                      children: [
                                        if (canSubmitPayment)
                                          TextButton.icon(
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            onPressed: () =>
                                                showSubmitPaymentSheet(
                                                  context,
                                                  ref,
                                                  preselectedStudentId: s.id,
                                                ),
                                            icon: const Icon(
                                              Icons.add_card_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('Payment'),
                                          ),
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          onPressed: () =>
                                              showBookLessonForStudentSheet(
                                                context,
                                                ref,
                                                student: s,
                                              ),
                                          icon: const Icon(
                                            Icons.calendar_month_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Book'),
                                        ),
                                        const Spacer(),
                                        TextButton(
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          onPressed: () =>
                                              showStudentDetailSheet(
                                                context,
                                                ref,
                                                student: s,
                                                canAssignPackage:
                                                    canAssignPackage,
                                                canSubmitPayment:
                                                    canSubmitPayment,
                                                canEditProfile: canEditProfile,
                                              ),
                                          child: const Text('Profile & Family'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
