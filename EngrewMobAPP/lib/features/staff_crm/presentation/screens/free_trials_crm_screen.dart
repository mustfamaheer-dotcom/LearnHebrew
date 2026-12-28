import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/permission_codes.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/staff_crm_repository.dart';

/// Full-parity **Liquid Glass** Free Trials CRM Screen (`AppRoutes.crmTrials`)
/// matching `frontend/src/components/admin/FreeTrialsTab.tsx` 1:1.
class FreeTrialsCrmScreen extends ConsumerStatefulWidget {
  const FreeTrialsCrmScreen({super.key});

  @override
  ConsumerState<FreeTrialsCrmScreen> createState() =>
      _FreeTrialsCrmScreenState();
}

class _FreeTrialsCrmScreenState extends ConsumerState<FreeTrialsCrmScreen> {
  String _statusFilter = 'ALL';
  String _langFilter = 'ALL';
  String _teacherFilter = 'ALL';
  String _search = '';
  String? _busyTrialId;

  Color _statusColor(String status) => switch (status.toUpperCase()) {
    'COMPLETED' => EngrewColors.teal400,
    'CONVERTED' => EngrewColors.liveLight,
    'NO_SHOW' => const Color(0xFFF59E0B),
    'CANCELLED' => const Color(0xFFEF4444),
    _ => const Color(0xFF3B82F6),
  };

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFDC2626) : null,
      ),
    );
  }

  Future<void> _openCreateOrEditSheet({FreeTrialItem? editing}) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FreeTrialFormSheet(editing: editing),
    );
  }

  Future<void> _quickUpdateStatus(
    FreeTrialItem trial,
    String nextStatus,
  ) async {
    if (nextStatus == trial.status) return;
    setState(() => _busyTrialId = trial.id);
    try {
      await ref
          .read(staffCrmRepositoryProvider)
          .updateFreeTrialStatus(trial.id, status: nextStatus);
      ref.invalidate(freeTrialsResponseProvider);
      _showSnack('Status updated to $nextStatus');
    } on AppFailure catch (e) {
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busyTrialId = null);
    }
  }

  Future<void> _convertToStudent(FreeTrialItem trial) async {
    final confirmed = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Convert to Student',
      message:
          'Convert "${trial.studentName}" into a registered Student account? (Temporary password: Student@2026!)',
      confirmLabel: 'Convert',
      cancelLabel: 'Cancel',
      icon: Icons.person_add_alt_1_rounded,
    );
    if (confirmed != true) return;
    setState(() => _busyTrialId = trial.id);
    try {
      final alreadyExisted = await ref
          .read(staffCrmRepositoryProvider)
          .convertTrial(trial.id);
      ref.invalidate(freeTrialsResponseProvider);
      ref.invalidate(crmStudentsProvider);
      _showSnack(
        alreadyExisted
            ? '${trial.studentName} linked to existing student & marked Converted!'
            : 'Student account created for ${trial.studentName} (Temp: Student@2026!)',
      );
    } on AppFailure catch (e) {
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busyTrialId = null);
    }
  }

  Future<void> _deleteTrial(FreeTrialItem trial) async {
    final confirmed = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Delete Free Trial',
      message: 'Delete the free trial booking for "${trial.studentName}"?',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: Icons.delete_outline_rounded,
      isDestructive: true,
    );
    if (confirmed != true) return;
    setState(() => _busyTrialId = trial.id);
    try {
      await ref.read(staffCrmRepositoryProvider).deleteFreeTrial(trial.id);
      ref.invalidate(freeTrialsResponseProvider);
      _showSnack('Free trial deleted');
    } on AppFailure catch (e) {
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busyTrialId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final currentUser = authState is AuthAuthenticated ? authState.user : null;

    final canCreate =
        currentUser == null ||
        currentUser.role.isCrmTier ||
        currentUser.hasPermission(PermissionCodes.freeTrialsCreate);
    final canManage =
        currentUser == null ||
        currentUser.role.isCrmTier ||
        currentUser.hasPermission(PermissionCodes.freeTrialsManage);
    final canConvert =
        currentUser == null ||
        currentUser.role.isCrmTier ||
        currentUser.hasPermission(PermissionCodes.freeTrialsConvert);

    final trialsAsync = ref.watch(freeTrialsResponseProvider);
    final teachers = ref.watch(crmTeachersProvider).asData?.value ?? const [];

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navTrials),
        actions: [
          if (canCreate)
            IconButton(
              tooltip: 'Create Free Trial',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => _openCreateOrEditSheet(),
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
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(freeTrialsResponseProvider);
                await ref.read(freeTrialsResponseProvider.future);
              },
              child: trialsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => ListView(
                  padding: const EdgeInsets.all(EngrewSpacing.xl),
                  children: [Center(child: Text(err.toString()))],
                ),
                data: (res) {
                  final stats = res.stats;
                  final trials = res.trials
                      .where((t) {
                        if (_statusFilter != 'ALL' &&
                            t.status.toUpperCase() != _statusFilter) {
                          return false;
                        }
                        if (_langFilter != 'ALL' &&
                            t.targetLanguage.toLowerCase() != _langFilter) {
                          return false;
                        }
                        if (_teacherFilter != 'ALL' &&
                            t.teacherId != _teacherFilter) {
                          return false;
                        }
                        if (_search.trim().isNotEmpty) {
                          final q = _search.toLowerCase();
                          return t.studentName.toLowerCase().contains(q) ||
                              t.studentPhone.toLowerCase().contains(q) ||
                              (t.studentEmail ?? '').toLowerCase().contains(
                                q,
                              ) ||
                              (t.notes ?? '').toLowerCase().contains(q);
                        }
                        return true;
                      })
                      .toList(growable: false);

                  return CustomScrollView(
                    slivers: [
                      // KPI Strip
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.xs,
                            EngrewSpacing.lg,
                            EngrewSpacing.sm,
                          ),
                          child: Column(
                            children: [
                              SizedBox(
                                height: 84,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: [
                                    _TrialKpiTile(
                                      label: 'Total',
                                      value: '${stats.total}',
                                      color: EngrewColors.teal400,
                                    ),
                                    const SizedBox(width: 8),
                                    _TrialKpiTile(
                                      label: 'Scheduled',
                                      value: '${stats.scheduled}',
                                      color: const Color(0xFF3B82F6),
                                    ),
                                    const SizedBox(width: 8),
                                    _TrialKpiTile(
                                      label: 'Completed',
                                      value: '${stats.completed}',
                                      color: EngrewColors.teal500,
                                    ),
                                    const SizedBox(width: 8),
                                    _TrialKpiTile(
                                      label: 'Converted',
                                      value:
                                          '${stats.converted} (${stats.conversionRate}%)',
                                      color: EngrewColors.liveLight,
                                    ),
                                    const SizedBox(width: 8),
                                    _TrialKpiTile(
                                      label: 'No-Show/Canc',
                                      value:
                                          '${stats.noShow + stats.cancelled}',
                                      color: const Color(0xFFF59E0B),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: EngrewSpacing.sm),

                              // Search Bar
                              TextField(
                                onChanged: (v) => setState(() => _search = v),
                                onTapOutside: (_) => FocusManager
                                    .instance
                                    .primaryFocus
                                    ?.unfocus(),
                                decoration: InputDecoration(
                                  hintText:
                                      'Search by name, phone, email, notes...',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                              const SizedBox(height: EngrewSpacing.xs),

                              // Status Chips
                              SizedBox(
                                height: 38,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: [
                                    for (final s in const [
                                      ('ALL', 'All'),
                                      ('SCHEDULED', 'Scheduled'),
                                      ('COMPLETED', 'Completed'),
                                      ('CONVERTED', 'Converted'),
                                      ('NO_SHOW', 'No-Show'),
                                      ('CANCELLED', 'Cancelled'),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 6,
                                        ),
                                        child: ChoiceChip(
                                          label: Text(s.$2),
                                          selected: _statusFilter == s.$1,
                                          onSelected: (_) {
                                            HapticFeedback.selectionClick();
                                            setState(
                                              () => _statusFilter = s.$1,
                                            );
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: EngrewSpacing.xs),

                              // Language & Teacher Filters
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _langFilter,
                                      isDense: true,
                                      decoration: const InputDecoration(
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'ALL',
                                          child: Text('All Languages'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'en',
                                          child: Text('English'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'he',
                                          child: Text('Hebrew'),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _langFilter = v);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue:
                                          _teacherFilter == 'ALL' ||
                                              teachers.any(
                                                (t) => t.id == _teacherFilter,
                                              )
                                          ? _teacherFilter
                                          : 'ALL',
                                      isDense: true,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                      ),
                                      items: [
                                        const DropdownMenuItem(
                                          value: 'ALL',
                                          child: Text('All Teachers'),
                                        ),
                                        for (final t in teachers)
                                          DropdownMenuItem(
                                            value: t.id,
                                            child: Text(
                                              t.fullName,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _teacherFilter = v);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (trials.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(EngrewSpacing.xl),
                            child: LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 26,
                              padding: const EdgeInsets.all(EngrewSpacing.xxl),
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
                                    'No free trial leads found.',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 6),
                                  if (canCreate)
                                    EngrewButton(
                                      label: 'Book Free Trial',
                                      icon: Icons.add_rounded,
                                      onPressed: () => _openCreateOrEditSheet(),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.xs,
                            EngrewSpacing.lg,
                            132,
                          ),
                          sliver: SliverList.separated(
                            itemCount: trials.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: EngrewSpacing.sm),
                            itemBuilder: (ctx, i) {
                              final t = trials[i];
                              final badgeColor = _statusColor(t.status);
                              final isBusy = _busyTrialId == t.id;

                              return LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 22,
                                padding: const EdgeInsets.all(EngrewSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            color: EngrewColors.olive500
                                                .withValues(alpha: 0.16),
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
                                                      t.studentName,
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
                                                  if (t.levelEstimate != null)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            left: 6,
                                                          ),
                                                      child: Text(
                                                        t.levelEstimate!,
                                                        style: theme
                                                            .textTheme
                                                            .labelSmall
                                                            ?.copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color:
                                                                  EngrewColors
                                                                      .teal400,
                                                            ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              Text(
                                                '${t.studentPhone}${t.studentEmail != null ? ' · ${t.studentEmail}' : ''}',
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
                                        // Quick Status Menu
                                        PopupMenuButton<String>(
                                          enabled: canManage && !isBusy,
                                          onSelected: (next) =>
                                              _quickUpdateStatus(t, next),
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(
                                              value: 'SCHEDULED',
                                              child: Text('Scheduled'),
                                            ),
                                            PopupMenuItem(
                                              value: 'COMPLETED',
                                              child: Text('Completed'),
                                            ),
                                            PopupMenuItem(
                                              value: 'CONVERTED',
                                              child: Text('Converted'),
                                            ),
                                            PopupMenuItem(
                                              value: 'NO_SHOW',
                                              child: Text('No-Show'),
                                            ),
                                            PopupMenuItem(
                                              value: 'CANCELLED',
                                              child: Text('Cancelled'),
                                            ),
                                          ],
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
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
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  t.status,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                    color: badgeColor,
                                                  ),
                                                ),
                                                if (canManage)
                                                  Icon(
                                                    Icons
                                                        .arrow_drop_down_rounded,
                                                    size: 14,
                                                    color: badgeColor,
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: EngrewSpacing.xs),
                                    Text(
                                      '${t.teacherName ?? 'Unassigned'} · ${IsraelTime.formatDateShort(t.scheduledAt)} ${IsraelTime.format12h(t.scheduledAt)} (${t.durationMinutes}m)${t.source != null ? ' · ${t.source}' : ''}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: EngrewColors.mutedText(
                                              theme.brightness,
                                            ),
                                          ),
                                    ),
                                    if ((t.notes ?? '').isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Notes: ${t.notes}',
                                        style: theme.textTheme.bodySmall,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                    if ((t.teacherFeedback ?? '')
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Feedback: ${t.teacherFeedback}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontStyle: FontStyle.italic,
                                              color: EngrewColors.mutedText(
                                                theme.brightness,
                                              ),
                                            ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                    const SizedBox(height: EngrewSpacing.xs),
                                    Row(
                                      children: [
                                        IconButton(
                                          tooltip: 'WhatsApp',
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(
                                            Icons.chat_rounded,
                                            color: EngrewColors.liveLight,
                                            size: 20,
                                          ),
                                          onPressed: () {
                                            final digits = t.studentPhone
                                                .replaceAll(
                                                  RegExp(r'[^0-9]'),
                                                  '',
                                                );
                                            if (digits.isNotEmpty) {
                                              launchUrl(
                                                Uri.parse(
                                                  'https://wa.me/$digits',
                                                ),
                                                mode: LaunchMode
                                                    .externalApplication,
                                              );
                                            }
                                          },
                                        ),
                                        if ((t.meetingLink ?? '').isNotEmpty)
                                          IconButton(
                                            tooltip: 'Zoom / Meeting',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.videocam_rounded,
                                              color: Color(0xFF3B82F6),
                                              size: 20,
                                            ),
                                            onPressed: () => launchUrl(
                                              Uri.parse(t.meetingLink!),
                                              mode: LaunchMode
                                                  .externalApplication,
                                            ),
                                          ),
                                        if (canManage)
                                          IconButton(
                                            tooltip: 'Edit / Reschedule',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 20,
                                            ),
                                            onPressed: isBusy
                                                ? null
                                                : () => _openCreateOrEditSheet(
                                                    editing: t,
                                                  ),
                                          ),
                                        if (canManage)
                                          IconButton(
                                            tooltip: 'Delete',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: Color(0xFFEF4444),
                                              size: 20,
                                            ),
                                            onPressed: isBusy
                                                ? null
                                                : () => _deleteTrial(t),
                                          ),
                                        const Spacer(),
                                        if (t.status != 'CONVERTED' &&
                                            canConvert)
                                          FilledButton.icon(
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  EngrewColors.olive500,
                                              foregroundColor: Colors.white,
                                              shape: const StadiumBorder(),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            onPressed: isBusy
                                                ? null
                                                : () => _convertToStudent(t),
                                            icon: const Icon(
                                              Icons.person_add_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('Convert'),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrialKpiTile extends StatelessWidget {
  const _TrialKpiTile({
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
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: EngrewColors.mutedText(theme.brightness),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FreeTrialFormSheet extends ConsumerStatefulWidget {
  const _FreeTrialFormSheet({this.editing});

  final FreeTrialItem? editing;

  @override
  ConsumerState<_FreeTrialFormSheet> createState() =>
      _FreeTrialFormSheetState();
}

class _FreeTrialFormSheetState extends ConsumerState<_FreeTrialFormSheet> {
  late bool _existingStudentMode;
  String? _studentId;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _meetingCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _feedbackCtrl;

  String _nativeLanguage = 'ar';
  String _targetLanguage = 'en';
  String _levelEstimate = 'A1';
  String _source = 'SALES';
  String _status = 'SCHEDULED';
  String? _teacherId;
  int _durationMinutes = 25;
  late DateTime _scheduledDate;
  late TimeOfDay _scheduledTime;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _existingStudentMode = e?.studentId != null;
    _studentId = e?.studentId;
    _nameCtrl = TextEditingController(text: e?.studentName ?? '');
    _phoneCtrl = TextEditingController(text: e?.studentPhone ?? '');
    _emailCtrl = TextEditingController(text: e?.studentEmail ?? '');
    _meetingCtrl = TextEditingController(text: e?.meetingLink ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _feedbackCtrl = TextEditingController(text: e?.teacherFeedback ?? '');
    _nativeLanguage = ['ar', 'he', 'en'].contains(e?.nativeLanguage)
        ? e!.nativeLanguage!
        : 'ar';
    _targetLanguage = ['en', 'he', 'ar'].contains(e?.targetLanguage)
        ? e!.targetLanguage
        : 'en';
    _levelEstimate = e?.levelEstimate ?? 'A1';
    _source = e?.source ?? 'SALES';
    _status = e?.status ?? 'SCHEDULED';
    _teacherId = e?.teacherId;
    _durationMinutes = e?.durationMinutes ?? 25;
    final initialDt =
        (e?.scheduledAt ?? DateTime.now().add(const Duration(hours: 2)))
            .toLocal();
    _scheduledDate = DateTime(initialDt.year, initialDt.month, initialDt.day);
    _scheduledTime = TimeOfDay(hour: initialDt.hour, minute: initialDt.minute);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _meetingCtrl.dispose();
    _notesCtrl.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 120)),
    );
    if (picked != null && mounted) setState(() => _scheduledDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime,
    );
    if (picked != null && mounted) setState(() => _scheduledTime = picked);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Full name and valid phone number are required.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final scheduledAt = DateTime(
      _scheduledDate.year,
      _scheduledDate.month,
      _scheduledDate.day,
      _scheduledTime.hour,
      _scheduledTime.minute,
    );

    try {
      final repo = ref.read(staffCrmRepositoryProvider);
      if (widget.editing != null) {
        await repo.updateFreeTrial(
          widget.editing!.id,
          studentName: _nameCtrl.text,
          studentEmail: _emailCtrl.text,
          studentPhone: _phoneCtrl.text,
          nativeLanguage: _nativeLanguage,
          targetLanguage: _targetLanguage,
          levelEstimate: _levelEstimate,
          teacherId: _teacherId,
          scheduledAt: scheduledAt,
          durationMinutes: _durationMinutes,
          meetingLink: _meetingCtrl.text,
          source: _source,
          notes: _notesCtrl.text,
          status: _status,
          teacherFeedback: _feedbackCtrl.text,
        );
      } else {
        await repo.createFreeTrial(
          studentId: _existingStudentMode ? _studentId : null,
          studentName: _nameCtrl.text,
          studentEmail: _emailCtrl.text,
          studentPhone: _phoneCtrl.text,
          nativeLanguage: _nativeLanguage,
          targetLanguage: _targetLanguage,
          levelEstimate: _levelEstimate,
          teacherId: _teacherId,
          scheduledAt: scheduledAt,
          durationMinutes: _durationMinutes,
          meetingLink: _meetingCtrl.text,
          source: _source,
          notes: _notesCtrl.text,
        );
      }
      ref.invalidate(freeTrialsResponseProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.editing != null
                  ? 'Free trial updated!'
                  : 'Free trial booked successfully!',
            ),
          ),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final teachers = ref.watch(crmTeachersProvider).asData?.value ?? const [];
    final students = ref.watch(crmStudentsProvider).asData?.value ?? const [];

    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: EdgeInsets.fromLTRB(
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF061A22) : Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.editing != null
                        ? 'Edit Free Trial'
                        : 'Create Free Trial Booking',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (widget.editing == null) ...[
              const SizedBox(height: EngrewSpacing.xs),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('New Prospect')),
                  ButtonSegment(value: true, label: Text('Existing Student')),
                ],
                selected: {_existingStudentMode},
                onSelectionChanged: (s) =>
                    setState(() => _existingStudentMode = s.first),
              ),
              if (_existingStudentMode && students.isNotEmpty) ...[
                const SizedBox(height: EngrewSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue:
                      students.any((s) => s.studentLookupId == _studentId)
                      ? _studentId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Select Existing Student',
                  ),
                  items: [
                    for (final s in students)
                      DropdownMenuItem(
                        value: s.studentLookupId,
                        child: Text(
                          '${s.fullName} (${s.email})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    final found = students
                        .where((s) => s.studentLookupId == v)
                        .firstOrNull;
                    setState(() {
                      _studentId = v;
                      if (found != null) {
                        _nameCtrl.text = found.fullName;
                        _emailCtrl.text = found.email;
                        _phoneCtrl.text = found.phone ?? '';
                      }
                    });
                  },
                ),
              ],
            ],
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name *'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone / WhatsApp *',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email (optional)'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _targetLanguage,
                    decoration: const InputDecoration(labelText: 'Target Lang'),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'he', child: Text('Hebrew')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _targetLanguage = v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _nativeLanguage,
                    decoration: const InputDecoration(labelText: 'Native Lang'),
                    items: const [
                      DropdownMenuItem(value: 'ar', child: Text('Arabic')),
                      DropdownMenuItem(value: 'he', child: Text('Hebrew')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _nativeLanguage = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _levelEstimate,
                    decoration: const InputDecoration(labelText: 'Level'),
                    items: const [
                      DropdownMenuItem(
                        value: 'UNKNOWN',
                        child: Text('Unknown'),
                      ),
                      DropdownMenuItem(value: 'A1', child: Text('A1')),
                      DropdownMenuItem(value: 'A2', child: Text('A2')),
                      DropdownMenuItem(value: 'B1', child: Text('B1')),
                      DropdownMenuItem(value: 'B2', child: Text('B2')),
                      DropdownMenuItem(value: 'C1', child: Text('C1')),
                      DropdownMenuItem(value: 'C2', child: Text('C2')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _levelEstimate = v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _source,
                    decoration: const InputDecoration(labelText: 'Source'),
                    items: const [
                      DropdownMenuItem(value: 'SALES', child: Text('Sales')),
                      DropdownMenuItem(value: 'CS', child: Text('CS')),
                      DropdownMenuItem(value: 'ADMIN', child: Text('Admin')),
                      DropdownMenuItem(
                        value: 'WHATSAPP',
                        child: Text('WhatsApp'),
                      ),
                      DropdownMenuItem(
                        value: 'PLACEMENT_TEST',
                        child: Text('Placement'),
                      ),
                      DropdownMenuItem(
                        value: 'WEBSITE',
                        child: Text('Website'),
                      ),
                      DropdownMenuItem(
                        value: 'REFERRAL',
                        child: Text('Referral'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _source = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: teachers.any((t) => t.id == _teacherId)
                  ? _teacherId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Assign Teacher'),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('-- Assign Later --'),
                ),
                for (final t in teachers)
                  DropdownMenuItem(value: t.id, child: Text(t.fullName)),
              ],
              onChanged: (v) {
                final found = teachers.where((t) => t.id == v).firstOrNull;
                setState(() {
                  _teacherId = v;
                  if (_meetingCtrl.text.isEmpty &&
                      (found?.defaultZoomLink ?? '').isNotEmpty) {
                    _meetingCtrl.text = found!.defaultZoomLink!;
                  }
                });
              },
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      '${_scheduledDate.year}-${_scheduledDate.month.toString().padLeft(2, '0')}-${_scheduledDate.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: Text(_scheduledTime.format(context)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            DropdownButtonFormField<int>(
              initialValue: _durationMinutes,
              decoration: const InputDecoration(labelText: 'Duration'),
              items: const [
                DropdownMenuItem(value: 15, child: Text('15 min')),
                DropdownMenuItem(value: 25, child: Text('25 min')),
                DropdownMenuItem(value: 30, child: Text('30 min')),
                DropdownMenuItem(value: 40, child: Text('40 min')),
                DropdownMenuItem(value: 55, child: Text('55 min')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _durationMinutes = v);
              },
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _meetingCtrl,
              decoration: const InputDecoration(
                labelText: 'Zoom / Meeting Link',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Sales / Admin Notes',
              ),
            ),
            if (widget.editing != null) ...[
              const SizedBox(height: EngrewSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(
                    value: 'SCHEDULED',
                    child: Text('Scheduled'),
                  ),
                  DropdownMenuItem(
                    value: 'COMPLETED',
                    child: Text('Completed'),
                  ),
                  DropdownMenuItem(
                    value: 'CONVERTED',
                    child: Text('Converted'),
                  ),
                  DropdownMenuItem(value: 'NO_SHOW', child: Text('No-Show')),
                  DropdownMenuItem(
                    value: 'CANCELLED',
                    child: Text('Cancelled'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
              const SizedBox(height: EngrewSpacing.sm),
              TextField(
                controller: _feedbackCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Teacher Feedback (Post-Trial)',
                ),
              ),
            ],
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: widget.editing != null
                  ? 'Save Changes'
                  : 'Book Free Trial',
              icon: Icons.event_available_rounded,
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
