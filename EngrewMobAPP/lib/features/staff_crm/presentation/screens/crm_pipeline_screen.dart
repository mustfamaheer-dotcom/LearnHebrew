import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/permission_codes.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/staff_crm_repository.dart';
import '../widgets/crm_sheets.dart';

/// Full-parity **Liquid Glass** Sales & Customer Success (CS) Pipeline &
/// Operations Hub (`AppRoutes.crmPipeline`) replacing `PhasePlaceholderScreen`.
///
/// Combines:
/// - **Overview**: Executive KPIs (Students, Approved/Pending Payments,
///   Active Packages, Upcoming Lessons, Expiring Quotas <7d, Attendance Rate,
///   Free Trials Conversion %), Quick Actions, Recent Payment Submissions, and
///   Next Live Sessions (Israel Time).
/// - **Bookings & Attendance**: Full session schedule with Zoom join links,
///   attendance auditing (`ATTENDED`/`ABSENT`), and teacher notes.
/// - **Surveys**: Teacher reviews & ratings with 7-day edit-lock badges.
class CrmPipelineScreen extends ConsumerStatefulWidget {
  const CrmPipelineScreen({super.key});

  @override
  ConsumerState<CrmPipelineScreen> createState() => _CrmPipelineScreenState();
}

class _CrmPipelineScreenState extends ConsumerState<CrmPipelineScreen> {
  int _sectionIndex = 0; // 0 = Overview, 1 = Bookings & Attendance, 2 = Surveys

  Future<void> _refreshAll() async {
    ref.invalidate(crmStudentsProvider);
    ref.invalidate(crmPaymentsProvider);
    ref.invalidate(crmPackagesProvider);
    ref.invalidate(crmLessonsProvider);
    ref.invalidate(freeTrialsResponseProvider);
    ref.invalidate(crmSurveysProvider);
    await Future.wait([
      ref
          .read(crmStudentsProvider.future)
          .catchError((_) => <CrmStudentItem>[]),
      ref.read(crmLessonsProvider.future).catchError((_) => <CrmLessonItem>[]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;
    final isCs = user?.role == UserRole.cs;

    final studentsAsync = ref.watch(crmStudentsProvider);
    final paymentsAsync = ref.watch(crmPaymentsProvider);
    final packagesAsync = ref.watch(crmPackagesProvider);
    final lessonsAsync = ref.watch(crmLessonsProvider);
    final trialsAsync = ref.watch(freeTrialsResponseProvider);
    final surveysAsync = ref.watch(crmSurveysProvider);

    final students = studentsAsync.asData?.value ?? const <CrmStudentItem>[];
    final payments = paymentsAsync.asData?.value ?? const <CrmPaymentItem>[];
    final packages = packagesAsync.asData?.value ?? const <CrmPackageItem>[];
    final lessons = lessonsAsync.asData?.value ?? const <CrmLessonItem>[];
    final trialStats =
        trialsAsync.asData?.value.stats ?? const FreeTrialStats();

    final upcomingLessons = lessons
        .where((l) => l.status.toUpperCase() == 'SCHEDULED')
        .toList(growable: false);
    final completedLessons = lessons
        .where((l) => l.status.toUpperCase() == 'COMPLETED')
        .toList(growable: false);
    final attendedCount = completedLessons
        .where((l) => l.attendanceStatus?.toUpperCase() == 'ATTENDED')
        .length;
    final attendanceRate = completedLessons.isEmpty
        ? 100
        : ((attendedCount / completedLessons.length) * 100).round();
    final expiringStudents = students
        .where((s) => s.hasExpiringBalance)
        .toList(growable: false);
    final approvedPayments = payments
        .where((p) => p.status.toUpperCase() == 'APPROVED')
        .length;
    final pendingPayments = payments
        .where((p) => p.status.toUpperCase() == 'PENDING')
        .length;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navPipeline),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => context.push(AppRoutes.notifications),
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
                        label: Text('Overview'),
                        icon: Icon(Icons.analytics_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text('Sessions'),
                        icon: Icon(Icons.calendar_month_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: 2,
                        label: Text('Surveys'),
                        icon: Icon(Icons.reviews_outlined, size: 16),
                      ),
                    ],
                    selected: {_sectionIndex},
                    onSelectionChanged: (sel) {
                      HapticFeedback.selectionClick();
                      setState(() => _sectionIndex = sel.first);
                    },
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshAll,
                    child: switch (_sectionIndex) {
                      1 => _BookingsAndAttendanceList(
                        lessons: lessons,
                        completedLessons: completedLessons,
                        isLoading: lessonsAsync.isLoading,
                      ),
                      2 => _SurveysList(surveysAsync: surveysAsync),
                      _ => ListView(
                        padding: const EdgeInsets.fromLTRB(
                          EngrewSpacing.lg,
                          EngrewSpacing.xs,
                          EngrewSpacing.lg,
                          132,
                        ),
                        children: [
                          // Executive Banner
                          LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 24,
                            padding: const EdgeInsets.all(EngrewSpacing.lg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          EngrewRadii.pill,
                                        ),
                                        color: EngrewColors.olive500.withValues(
                                          alpha: 0.18,
                                        ),
                                      ),
                                      child: Text(
                                        isCs
                                            ? 'Customer Support Command'
                                            : 'Sales & Quotas Hub',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: EngrewColors.olive500,
                                            ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${trialStats.conversionRate}% trial conv.',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: EngrewColors.liveLight,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: EngrewSpacing.sm),
                                Text(
                                  isCs
                                      ? 'Student Support & Retention'
                                      : 'Student Enrollment & Package Sales',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: EngrewSpacing.md),
                                Row(
                                  children: [
                                    if (!isCs) ...[
                                      Expanded(
                                        child: EngrewButton(
                                          label: 'New Student',
                                          icon: Icons.person_add_rounded,
                                          onPressed: () =>
                                              showCreateStudentSheet(
                                                context,
                                                ref,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: EngrewButton(
                                          label: 'Submit Proof',
                                          icon: Icons.cloud_upload_rounded,
                                          variant: EngrewButtonVariant.accent,
                                          onPressed: () =>
                                              showSubmitPaymentSheet(
                                                context,
                                                ref,
                                              ),
                                        ),
                                      ),
                                    ] else ...[
                                      Expanded(
                                        child: EngrewButton(
                                          label: 'Student Balances',
                                          icon: Icons.groups_rounded,
                                          onPressed: () =>
                                              context.go(AppRoutes.crmStudents),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: EngrewButton(
                                          label: 'Free Trials',
                                          icon: Icons.card_giftcard_rounded,
                                          variant: EngrewButtonVariant.accent,
                                          onPressed: () =>
                                              context.go(AppRoutes.crmTrials),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: EngrewSpacing.md),

                          // 4-Card KPI Grid
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: EngrewSpacing.sm,
                            crossAxisSpacing: EngrewSpacing.sm,
                            childAspectRatio: 1.65,
                            children: [
                              _KpiCard(
                                title: 'Total Students',
                                value: '${students.length}',
                                subtitle: 'Active profiles',
                                icon: Icons.groups_rounded,
                                color: const Color(0xFF3B82F6),
                              ),
                              _KpiCard(
                                title: isCs
                                    ? 'Upcoming Lessons'
                                    : 'Approved Payments',
                                value: isCs
                                    ? '${upcomingLessons.length}'
                                    : '$approvedPayments',
                                subtitle: isCs
                                    ? 'Scheduled (IST)'
                                    : 'Credited quotas',
                                icon: isCs
                                    ? Icons.calendar_today_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: EngrewColors.liveLight,
                              ),
                              _KpiCard(
                                title: isCs
                                    ? 'Expiring (<7d)'
                                    : 'Pending Review',
                                value: isCs
                                    ? '${expiringStudents.length}'
                                    : '$pendingPayments',
                                subtitle: isCs
                                    ? 'Need reminder'
                                    : 'Awaiting admin',
                                icon: Icons.schedule_rounded,
                                color: const Color(0xFFF59E0B),
                              ),
                              _KpiCard(
                                title: isCs
                                    ? 'Attendance Rate'
                                    : 'Active Packages',
                                value: isCs
                                    ? '$attendanceRate%'
                                    : '${packages.length}',
                                subtitle: isCs
                                    ? 'Completed classes'
                                    : '30-day validity',
                                icon: isCs
                                    ? Icons.verified_rounded
                                    : Icons.layers_rounded,
                                color: const Color(0xFFA855F7),
                              ),
                            ],
                          ),

                          // Expiring Balances Alert Banner
                          if (expiringStudents.isNotEmpty) ...[
                            const SizedBox(height: EngrewSpacing.md),
                            LiquidGlassSurface(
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
                                          .withValues(alpha: 0.18),
                                    ),
                                    child: const Icon(
                                      Icons.warning_amber_rounded,
                                      color: Color(0xFFF59E0B),
                                    ),
                                  ),
                                  const SizedBox(width: EngrewSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${expiringStudents.length} Student(s) Expiring Soon',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        Text(
                                          'Unused session balances expire within 7 days.',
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
                                  TextButton(
                                    onPressed: () =>
                                        context.go(AppRoutes.crmStudents),
                                    child: const Text('View'),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Recent Payment Submissions (Sales / Admin)
                          if (payments.isNotEmpty) ...[
                            const SizedBox(height: EngrewSpacing.lg),
                            Row(
                              children: [
                                Text(
                                  'Recent Payment Submissions',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () =>
                                      context.go(AppRoutes.crmPayments),
                                  child: const Text('View All'),
                                ),
                              ],
                            ),
                            const SizedBox(height: EngrewSpacing.xs),
                            for (final p in payments.take(4))
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: EngrewSpacing.xs,
                                ),
                                child: LiquidGlassSurface(
                                  forceGlass: true,
                                  borderRadius: 18,
                                  padding: const EdgeInsets.all(
                                    EngrewSpacing.md,
                                  ),
                                  child: Row(
                                    children: [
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
                                          ],
                                        ),
                                      ),
                                      if ((p.screenshotUrl ?? '').isNotEmpty)
                                        IconButton(
                                          tooltip: 'View WebP Proof',
                                          icon: const Icon(
                                            Icons.visibility_outlined,
                                            size: 20,
                                          ),
                                          onPressed: () => showPaymentProofLightbox(
                                            context,
                                            ref,
                                            screenshotUrl: p.screenshotUrl!,
                                            subtitle:
                                                '${p.studentName} · ${p.packageName}',
                                          ),
                                        ),
                                      _StatusBadge(status: p.status),
                                    ],
                                  ),
                                ),
                              ),
                          ],

                          // Next Scheduled Live Sessions (Israel Time)
                          const SizedBox(height: EngrewSpacing.lg),
                          Row(
                            children: [
                              Text(
                                'Next Live Sessions (IST)',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _sectionIndex = 1),
                                child: const Text('All Sessions'),
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.xs),
                          if (upcomingLessons.isEmpty)
                            LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 18,
                              padding: const EdgeInsets.all(EngrewSpacing.lg),
                              child: Text(
                                'No upcoming sessions scheduled right now.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: EngrewColors.mutedText(
                                    theme.brightness,
                                  ),
                                ),
                              ),
                            )
                          else
                            for (final l in upcomingLessons.take(5))
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: EngrewSpacing.xs,
                                ),
                                child: _LessonRowCard(lesson: l),
                              ),
                        ],
                      ),
                    },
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

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 20,
      padding: const EdgeInsets.all(EngrewSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: EngrewColors.mutedText(theme.brightness),
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: 18, color: color),
            ],
          ),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            subtitle,
            style: theme.textTheme.labelSmall?.copyWith(
              color: EngrewColors.mutedText(theme.brightness),
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status.toUpperCase()) {
      'APPROVED' || 'COMPLETED' || 'ATTENDED' => EngrewColors.liveLight,
      'REJECTED' || 'CANCELLED' || 'ABSENT' => const Color(0xFFEF4444),
      'SCHEDULED' => const Color(0xFF3B82F6),
      _ => const Color(0xFFF59E0B),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(EngrewRadii.pill),
        color: color.withValues(alpha: 0.16),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _LessonRowCard extends StatelessWidget {
  const _LessonRowCard({required this.lesson, this.showAttendance = false});

  final CrmLessonItem lesson;
  final bool showAttendance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 18,
      padding: const EdgeInsets.all(EngrewSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${lesson.studentName} → ${lesson.teacherName}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${IsraelTime.formatDateShort(lesson.scheduledAt)} · ${IsraelTime.format12h(lesson.scheduledAt)} (${lesson.durationMinutes}m)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: EngrewColors.mutedText(theme.brightness),
                      ),
                    ),
                  ],
                ),
              ),
              if ((lesson.zoomLink ?? '').isNotEmpty)
                IconButton(
                  tooltip: 'Join Zoom',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.videocam_rounded,
                    color: Color(0xFF3B82F6),
                    size: 20,
                  ),
                  onPressed: () => launchUrl(
                    Uri.parse(lesson.zoomLink!),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              _StatusBadge(
                status: showAttendance
                    ? (lesson.attendanceStatus ?? 'UNRECORDED')
                    : lesson.status,
              ),
            ],
          ),
          if (showAttendance && (lesson.teacherNotes ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Teacher notes: ${lesson.teacherNotes}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: EngrewColors.mutedText(theme.brightness),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class _BookingsAndAttendanceList extends StatefulWidget {
  const _BookingsAndAttendanceList({
    required this.lessons,
    required this.completedLessons,
    required this.isLoading,
  });

  final List<CrmLessonItem> lessons;
  final List<CrmLessonItem> completedLessons;
  final bool isLoading;

  @override
  State<_BookingsAndAttendanceList> createState() =>
      _BookingsAndAttendanceListState();
}

class _BookingsAndAttendanceListState
    extends State<_BookingsAndAttendanceList> {
  bool _attendanceOnly = false;

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading && widget.lessons.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final items = _attendanceOnly ? widget.completedLessons : widget.lessons;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        EngrewSpacing.lg,
        EngrewSpacing.xs,
        EngrewSpacing.lg,
        132,
      ),
      children: [
        Row(
          children: [
            ChoiceChip(
              label: Text('All Bookings (${widget.lessons.length})'),
              selected: !_attendanceOnly,
              onSelected: (_) => setState(() => _attendanceOnly = false),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(
                'Attendance Audit (${widget.completedLessons.length})',
              ),
              selected: _attendanceOnly,
              onSelected: (_) => setState(() => _attendanceOnly = true),
            ),
          ],
        ),
        const SizedBox(height: EngrewSpacing.sm),
        if (items.isEmpty)
          LiquidGlassSurface(
            forceGlass: true,
            borderRadius: 20,
            padding: const EdgeInsets.all(EngrewSpacing.xl),
            child: const Center(child: Text('No sessions found.')),
          )
        else
          for (final l in items)
            Padding(
              padding: const EdgeInsets.only(bottom: EngrewSpacing.xs),
              child: _LessonRowCard(lesson: l, showAttendance: _attendanceOnly),
            ),
      ],
    );
  }
}

class _SurveysList extends StatelessWidget {
  const _SurveysList({required this.surveysAsync});

  final AsyncValue<List<CrmSurveyItem>> surveysAsync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return surveysAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text(err.toString())),
      data: (surveys) {
        if (surveys.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(EngrewSpacing.xl),
            children: const [
              LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 22,
                padding: EdgeInsets.all(EngrewSpacing.xl),
                child: Center(child: Text('No teacher surveys submitted yet.')),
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
          itemCount: surveys.length,
          separatorBuilder: (_, _) => const SizedBox(height: EngrewSpacing.sm),
          itemBuilder: (_, i) {
            final s = surveys[i];
            return LiquidGlassSurface(
              forceGlass: true,
              borderRadius: 20,
              padding: const EdgeInsets.all(EngrewSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${s.studentName} → ${s.teacherName}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(EngrewRadii.pill),
                          color:
                              (s.isLocked
                                      ? EngrewColors.slate600
                                      : EngrewColors.liveLight)
                                  .withValues(alpha: 0.16),
                        ),
                        child: Text(
                          s.isLocked ? 'Locked (>7d)' : 'Editable',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: s.isLocked
                                ? EngrewColors.mutedText(theme.brightness)
                                : EngrewColors.liveLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var star = 0; star < 5; star++)
                        Icon(
                          star < s.rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 16,
                          color: const Color(0xFFF59E0B),
                        ),
                      const SizedBox(width: 6),
                      Text(
                        '${s.rating}/5 · ${IsraelTime.formatDateShort(s.createdAt)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: EngrewColors.mutedText(theme.brightness),
                        ),
                      ),
                    ],
                  ),
                  if ((s.comment ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '"${s.comment}"',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}
