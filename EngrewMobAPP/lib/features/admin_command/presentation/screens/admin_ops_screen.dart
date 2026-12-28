import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../staff_crm/presentation/screens/free_trials_crm_screen.dart';
import '../../data/admin_command_repository.dart';
import '../widgets/admin_glass_sheet.dart';
import 'admin_content_bank_screen.dart';
import 'admin_packages_coupons_screen.dart';
import 'admin_reviews_hub_screen.dart';
import 'admin_teachers_calendar_screen.dart';

/// Full-parity **Liquid Glass** Admin Operations Hub (`Ops` tab).
///
/// Covers every website Admin Operations module with full CRUD parity:
/// - **Lesson Bookings** (Book, Complete, Edit Zoom/Notes, Cancel)
/// - **Teachers & Slots** (Weekly calendar, slots, Zoom & booking)
/// - **Free Trials CRM** (Lead pipeline, WhatsApp & conversion)
/// - **Placement Tests** (Submissions, Allow Retake, Convert to Student)
/// - **Packages & Coupons** (Full Packages & Coupons CRUD)
/// - **Content & Learning Bank** (Full CRUD for Shorts, Games, Homework, Store, Exams)
/// - **Reviews & Surveys** (Analytics, Lesson Reviews, Teacher Surveys, Review Links CRUD)
class AdminOpsScreen extends ConsumerWidget {
  const AdminOpsScreen({super.key});

  void _push(BuildContext context, Widget page) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final modules = [
      (
        title: 'Lesson Bookings',
        subtitle: 'Book, complete, edit Zoom & cancel lessons',
        icon: Icons.calendar_month_rounded,
        color: EngrewColors.teal500,
        page: const _AdminBookingsScreen(),
      ),
      (
        title: 'Teachers & Slots',
        subtitle: 'Weekly calendar, slots, Zoom & booking',
        icon: Icons.cast_for_education_rounded,
        color: const Color(0xFF0EA5E9),
        page: const AdminTeachersCalendarScreen(),
      ),
      (
        title: 'Free Trials CRM',
        subtitle: 'Lead pipeline, WhatsApp & conversion',
        icon: Icons.event_available_rounded,
        color: EngrewColors.olive500,
        page: const FreeTrialsCrmScreen(),
      ),
      (
        title: 'Placement Tests',
        subtitle: 'Guest CEFR leads, allow retake & convert',
        icon: Icons.explore_rounded,
        color: const Color(0xFFA855F7),
        page: const _AdminPlacementSubmissionsScreen(),
      ),
      (
        title: 'Packages & Coupons',
        subtitle: 'Create/edit bundles & promo discount codes',
        icon: Icons.local_offer_rounded,
        color: EngrewColors.goldAccent(theme.brightness),
        page: const AdminPackagesCouponsScreen(),
      ),
      (
        title: 'Content & Learning Bank',
        subtitle: 'CRUD for Shorts, Games, Homework, Store & Exams',
        icon: Icons.library_books_rounded,
        color: const Color(0xFFEC4899),
        page: const AdminContentBankScreen(),
      ),
      (
        title: 'Reviews & Surveys',
        subtitle: 'Analytics, feedback & verified review links',
        icon: Icons.star_rate_rounded,
        color: const Color(0xFFF59E0B),
        page: const AdminReviewsHubScreen(),
      ),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Operations Hub'),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                EngrewSpacing.lg,
                EngrewSpacing.sm,
                EngrewSpacing.lg,
                132,
              ),
              itemCount: modules.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: EngrewSpacing.sm),
              itemBuilder: (ctx, i) {
                final m = modules[i];
                return LiquidGlassSurface(
                  forceGlass: true,
                  borderRadius: 22,
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.md,
                      vertical: 8,
                    ),
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: m.color.withValues(alpha: 0.16),
                        border: Border.all(
                          color: m.color.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(m.icon, color: m.color, size: 24),
                    ),
                    title: Text(
                      m.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      m.subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: EngrewColors.mutedText(theme.brightness),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _push(ctx, m.page),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminBookingsScreen extends ConsumerStatefulWidget {
  const _AdminBookingsScreen();

  @override
  ConsumerState<_AdminBookingsScreen> createState() =>
      _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends ConsumerState<_AdminBookingsScreen> {
  String _status = 'ALL';

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openBookLessonSheet() async {
    final repo = ref.read(adminCommandRepositoryProvider);
    List<AdminUserItem> users = const [];
    List<Map<String, dynamic>> teachers = const [];
    try {
      final results = await Future.wait([
        repo.fetchUsers(role: 'STUDENT'),
        repo.fetchListEndpoint(ApiEndpoints.teachers, wrapKey: 'teachers'),
      ]);
      users = results[0] as List<AdminUserItem>;
      teachers = results[1] as List<Map<String, dynamic>>;
    } on AppFailure catch (e) {
      _showSnack(e.message);
      return;
    }
    if (!mounted) return;

    final students = users.where((u) => u.studentId != null).toList();
    if (students.isEmpty || teachers.isEmpty) {
      _showSnack('Need at least one student and one teacher to book a lesson.');
      return;
    }

    String studentId = students.first.studentId!;
    String teacherId = '${teachers.first['id']}';
    int duration = 25;
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = const TimeOfDay(hour: 16, minute: 0);
    final zoomCtrl = TextEditingController();
    bool booking = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Book Live Lesson',
      subtitle: 'Schedule a 1-on-1 lesson on behalf of a student',
      icon: Icons.event_available_rounded,
      accentColor: EngrewColors.teal400,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              value: studentId,
              decoration: const InputDecoration(labelText: 'Student'),
              items: [
                for (final s in students)
                  DropdownMenuItem(value: s.studentId, child: Text(s.fullName)),
              ],
              onChanged: (v) {
                if (v != null) setModalState(() => studentId = v);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: teacherId,
              decoration: const InputDecoration(labelText: 'Teacher'),
              items: [
                for (final t in teachers)
                  DropdownMenuItem(
                    value: '${t['id']}',
                    child: Text(() {
                      final u = t['user'] is Map ? t['user'] as Map : const {};
                      final n = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'
                          .trim();
                      return n.isEmpty ? 'Teacher' : n;
                    }()),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setModalState(() => teacherId = v);
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 180)),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setModalState(() => selectedTime = picked);
                      }
                    },
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: Text(selectedTime.format(ctx)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final d in const [25, 40, 55])
                  ChoiceChip(
                    label: Text('$d min'),
                    selected: duration == d,
                    onSelected: (_) => setModalState(() => duration = d),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: zoomCtrl,
              decoration: const InputDecoration(
                labelText: 'Zoom Link (optional)',
              ),
            ),
            const SizedBox(height: 14),
            EngrewButton(
              label: 'Confirm Booking',
              icon: Icons.check_circle_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: booking,
              onPressed: () async {
                setModalState(() => booking = true);
                final dt = DateTime(
                  selectedDate.year,
                  selectedDate.month,
                  selectedDate.day,
                  selectedTime.hour,
                  selectedTime.minute,
                );
                try {
                  await repo.bookLesson(
                    studentId: studentId,
                    teacherId: teacherId,
                    scheduledAt: dt,
                    durationMinutes: duration,
                    zoomLink: zoomCtrl.text,
                  );
                  ref.invalidate(adminBookingsProvider);
                  ref.invalidate(adminOverviewProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Lesson booked!');
                } on AppFailure catch (e) {
                  setModalState(() => booking = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openBookingActionsSheet(AdminLessonBookingItem b) {
    final zoomCtrl = TextEditingController(text: b.zoomLink ?? '');
    final notesCtrl = TextEditingController(text: b.teacherNotes ?? '');
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: '${b.studentName} ↔ ${b.teacherName}',
      subtitle:
          '${IsraelTime.formatDateShort(b.scheduledAt)} · ${IsraelTime.format12h(b.scheduledAt)} · ${b.status}',
      icon: Icons.video_camera_front_rounded,
      accentColor: EngrewColors.teal400,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: zoomCtrl,
              decoration: const InputDecoration(labelText: 'Zoom Link'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Lesson Notes'),
            ),
            const SizedBox(height: 12),
            EngrewButton(
              label: 'Save Zoom & Notes',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                setModalState(() => saving = true);
                try {
                  await ref.read(adminCommandRepositoryProvider).updateLesson(
                    b.id,
                    {
                      'zoomLink': zoomCtrl.text.trim().isEmpty
                          ? null
                          : zoomCtrl.text.trim(),
                      'teacherNotes': notesCtrl.text.trim().isEmpty
                          ? null
                          : notesCtrl.text.trim(),
                    },
                  );
                  ref.invalidate(adminBookingsProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Lesson updated.');
                } on AppFailure catch (e) {
                  setModalState(() => saving = false);
                  _showSnack(e.message);
                }
              },
            ),
            if (b.status == 'SCHEDULED') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        try {
                          await ref
                              .read(adminCommandRepositoryProvider)
                              .completeLesson(
                                b.id,
                                teacherNotes: notesCtrl.text,
                              );
                          ref.invalidate(adminBookingsProvider);
                          ref.invalidate(adminOverviewProvider);
                          _showSnack('Lesson marked completed!');
                        } on AppFailure catch (e) {
                          _showSnack(e.message);
                        }
                      },
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        color: EngrewColors.liveLight,
                      ),
                      label: const Text('Complete'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFEF4444),
                        side: const BorderSide(color: Color(0xFFEF4444)),
                      ),
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final ok = await showEngrewGlassConfirmDialog(
                          context: context,
                          title: 'Cancel Booking?',
                          message:
                              'Cancel ${b.studentName}\'s lesson with ${b.teacherName}?',
                          confirmLabel: 'Cancel Lesson',
                          cancelLabel: 'Keep',
                          icon: Icons.event_busy_rounded,
                          isDestructive: true,
                        );
                        if (ok != true) return;
                        try {
                          await ref
                              .read(adminCommandRepositoryProvider)
                              .cancelBooking(b.id);
                          ref.invalidate(adminBookingsProvider);
                          ref.invalidate(adminOverviewProvider);
                          _showSnack('Booking cancelled.');
                        } on AppFailure catch (e) {
                          _showSnack(e.message);
                        }
                      },
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Cancel'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(adminBookingsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Lesson Bookings'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.sm),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: EngrewColors.olive500,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _openBookLessonSheet,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Book'),
            ),
          ),
        ],
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                SizedBox(
                  height: 40,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.lg,
                    ),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final s in const [
                        'ALL',
                        'SCHEDULED',
                        'COMPLETED',
                        'CANCELLED',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(s),
                            selected: _status == s,
                            onSelected: (_) => setState(() => _status = s),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(adminBookingsProvider),
                    child: async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text(e.toString())),
                      data: (all) {
                        final list = _status == 'ALL'
                            ? all
                            : all
                                  .where((b) => b.status == _status)
                                  .toList(growable: false);
                        if (list.isEmpty) {
                          return const Center(
                            child: Text('No bookings found.'),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.md,
                            EngrewSpacing.lg,
                            132,
                          ),
                          itemCount: list.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (_, i) {
                            final b = list[i];
                            final badgeClr = switch (b.status) {
                              'COMPLETED' => EngrewColors.liveLight,
                              'CANCELLED' => const Color(0xFFEF4444),
                              _ => EngrewColors.teal400,
                            };
                            return LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 20,
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                onTap: () => _openBookingActionsSheet(b),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: EngrewSpacing.md,
                                  vertical: 6,
                                ),
                                title: Text(
                                  '${b.studentName} ↔ ${b.teacherName}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  '${IsraelTime.formatDateShort(b.scheduledAt)} · ${IsraelTime.format12h(b.scheduledAt)} · ${b.durationMinutes}m',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: EngrewColors.mutedText(
                                      theme.brightness,
                                    ),
                                  ),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    color: badgeClr.withValues(alpha: 0.16),
                                  ),
                                  child: Text(
                                    b.status,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: badgeClr,
                                    ),
                                  ),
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

class _AdminPlacementSubmissionsScreen extends ConsumerWidget {
  const _AdminPlacementSubmissionsScreen();

  static const _subsKey = (
    endpoint: ApiEndpoints.placementSubmissions,
    wrapKey: 'submissions',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(adminEndpointListProvider(_subsKey));
    final repo = ref.watch(adminCommandRepositoryProvider);

    void showSnack(String msg) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Placement Submissions'),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () async =>
                  ref.invalidate(adminEndpointListProvider(_subsKey)),
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(e.toString())),
                data: (items) {
                  if (items.isEmpty) {
                    return const Center(
                      child: Text('No placement test submissions yet.'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      EngrewSpacing.lg,
                      EngrewSpacing.md,
                      EngrewSpacing.lg,
                      132,
                    ),
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: EngrewSpacing.sm),
                    itemBuilder: (_, i) {
                      final s = items[i];
                      final id = '${s['id']}';
                      final name =
                          '${s['firstName'] ?? ''} ${s['lastName'] ?? ''}'
                              .trim();
                      final displayName = name.isEmpty
                          ? '${s['fullName'] ?? s['email'] ?? 'Candidate'}'
                          : name;
                      final level = (s['evaluatedLevel'] ?? s['level'] ?? 'A1')
                          .toString();
                      final score = s['score'];
                      final total = s['totalQuestions'];
                      final converted = s['convertedUserId'] != null;

                      return LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 22,
                        padding: const EdgeInsets.all(EngrewSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        displayName,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      Text(
                                        [
                                          if (s['email'] != null)
                                            '${s['email']}',
                                          if (s['phone'] != null)
                                            '${s['phone']}',
                                          if (score != null && total != null)
                                            'Score $score/$total',
                                        ].join(' · '),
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    color: const Color(0xFFA855F7)
                                        .withValues(alpha: 0.16),
                                  ),
                                  child: Text(
                                    level,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFA855F7),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () async {
                                    try {
                                      await repo.allowPlacementRetake(id);
                                      ref.invalidate(
                                        adminEndpointListProvider(_subsKey),
                                      );
                                      showSnack(
                                        'Retake unlocked for candidate.',
                                      );
                                    } on AppFailure catch (e) {
                                      showSnack(e.message);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.replay_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Allow Retake'),
                                ),
                                const SizedBox(width: 6),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: converted
                                        ? Colors.grey
                                        : EngrewColors.olive500,
                                    foregroundColor: Colors.white,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: converted
                                      ? null
                                      : () async {
                                          try {
                                            await repo
                                                .convertPlacementToStudent(id);
                                            ref.invalidate(
                                              adminEndpointListProvider(
                                                _subsKey,
                                              ),
                                            );
                                            ref.invalidate(adminUsersProvider);
                                            showSnack(
                                              'Candidate converted to Student!',
                                            );
                                          } on AppFailure catch (e) {
                                            showSnack(e.message);
                                          }
                                        },
                                  icon: const Icon(
                                    Icons.person_add_alt_1_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    converted ? 'Converted' : 'Convert',
                                  ),
                                ),
                              ],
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
        ),
      ),
    );
  }
}
