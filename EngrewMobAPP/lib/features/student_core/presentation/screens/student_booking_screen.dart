import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/student_extras_repository.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

const _shortDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// Modern **Liquid Glass** 1-on-1 Lesson Booking Studio (`S13`) anchored
/// strictly to `Asia/Jerusalem` (IST/IDT).
///
/// Features:
/// - **Step 1:** Segmented frosted duration selector (`25` / `40` / `55` min).
/// - **Step 2:** Unique **Teacher Cards with real photos** & open-slot counts.
/// - **Step 3:** Day-of-week filter pills + clean **3-column time slot grid**.
/// - **Sticky Liquid Glass Confirm Bar** with selected teacher photo & summary.
class StudentBookingScreen extends ConsumerStatefulWidget {
  const StudentBookingScreen({super.key});

  @override
  ConsumerState<StudentBookingScreen> createState() =>
      _StudentBookingScreenState();
}

class _StudentBookingScreenState extends ConsumerState<StudentBookingScreen> {
  int _selectedDuration = 25;
  bool _isRecurring = false;
  int _weeksCount = 4;
  String? _selectedTeacherId;
  int? _selectedDayOfWeek;
  TeacherOpenSlot? _selectedSlot;
  final List<TeacherOpenSlot> _recurringSlots = [];
  bool _submitting = false;

  Future<void> _confirmBooking(String? sessionTypeId) async {
    final authState = ref.read(authControllerProvider);
    if (authState is! AuthAuthenticated) return;
    if (_isRecurring && _recurringSlots.isEmpty) return;
    if (!_isRecurring && _selectedSlot == null) return;

    setState(() => _submitting = true);
    try {
      if (_isRecurring) {
        final primaryTeacherId = _recurringSlots.first.teacherId;
        await ref
            .read(studentExtrasRepositoryProvider)
            .bookRegularLessons(
              studentId: authState.user.studentLookupId,
              teacherId: primaryTeacherId,
              durationMinutes: _selectedDuration,
              sessionTypeId: sessionTypeId,
              weeksCount: _weeksCount,
              recurringSlots: [
                for (final s in _recurringSlots)
                  {'dayOfWeek': s.dayOfWeek, 'startTime': s.startTime},
              ],
            );
      } else {
        final slot = _selectedSlot!;
        final nowIsrael = IsraelTime.now();
        final targetDate =
            slot.date ?? _nextDateForDayOfWeek(nowIsrael, slot.dayOfWeek);
        final scheduledUtc = IsraelTime.slotToUtc(
          year: targetDate.year,
          month: targetDate.month,
          day: targetDate.day,
          startTime: slot.startTime,
        );
        await ref
            .read(studentCoreRepositoryProvider)
            .bookOneTimeLesson(
              studentId: authState.user.studentLookupId,
              teacherId: slot.teacherId,
              scheduledAtUtc: scheduledUtc,
              durationMinutes: _selectedDuration,
              timeSlotId: slot.id,
              sessionTypeId: sessionTypeId,
            );
      }
      ref.invalidate(studentDashboardProvider);
      ref.invalidate(studentLessonsProvider);
      ref.invalidate(studentWalletProvider);
      ref.invalidate(openTeacherSlotsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).bookingConfirmed),
          ),
        );
        context.pop();
      }
    } on ConflictFailure catch (e) {
      // Slot race between Web and Mobile: refresh open slots immediately.
      ref.invalidate(openTeacherSlotsProvider);
      if (mounted) {
        setState(() {
          _selectedSlot = null;
          _recurringSlots.clear();
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Resolves the next upcoming calendar date matching [dayOfWeek] (0=Sun..6=Sat).
  DateTime _nextDateForDayOfWeek(DateTime from, int dayOfWeek) {
    final currentSundayZero = from.weekday % 7;
    var delta = dayOfWeek - currentSundayZero;
    if (delta <= 0) delta += 7;
    return DateTime(from.year, from.month, from.day + delta);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final slotsAsync = ref.watch(openTeacherSlotsProvider);
    final dashboard = ref.watch(studentDashboardProvider).value;
    final sessionBalances =
        dashboard?.sessionBalances ?? const <SessionBalanceItem>[];
    SessionBalanceItem? activeBalance;
    for (final sb in sessionBalances) {
      if (sb.durationMinutes == _selectedDuration) {
        activeBalance = sb;
        break;
      }
    }
    final remainingQuota = activeBalance?.balance ?? 0;
    final hasSelection = _isRecurring
        ? _recurringSlots.isNotEmpty
        : _selectedSlot != null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.bookingWizardTitle),
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: slotsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(EngrewSpacing.xl),
                child: Text(err.toString(), textAlign: TextAlign.center),
              ),
            ),
            data: (slots) {
              // Build unique teacher directory with real avatar photos & counts.
              final teacherMap = <String, _TeacherSummary>{};
              for (final s in slots) {
                final existing = teacherMap[s.teacherId];
                if (existing == null) {
                  teacherMap[s.teacherId] = _TeacherSummary(
                    id: s.teacherId,
                    name: s.teacherName,
                    avatarUrl: s.teacherAvatarUrl,
                    slotCount: 1,
                  );
                } else {
                  teacherMap[s.teacherId] = existing.copyWith(
                    slotCount: existing.slotCount + 1,
                    avatarUrl: existing.avatarUrl ?? s.teacherAvatarUrl,
                  );
                }
              }
              final teachers = teacherMap.values.toList(growable: false);

              // Auto-pick first teacher when none selected so the grid is clean.
              final effectiveTeacherId =
                  (_selectedTeacherId != null &&
                      teacherMap.containsKey(_selectedTeacherId))
                  ? _selectedTeacherId!
                  : (teachers.isNotEmpty ? teachers.first.id : null);

              final teacherSlots = effectiveTeacherId == null
                  ? slots
                  : slots
                        .where((s) => s.teacherId == effectiveTeacherId)
                        .toList(growable: false);

              // Available days for this teacher (0=Sun..6=Sat).
              final availableDays =
                  teacherSlots
                      .map((s) => s.dayOfWeek.clamp(0, 6))
                      .toSet()
                      .toList()
                    ..sort();

              final effectiveDay =
                  (_selectedDayOfWeek != null &&
                      availableDays.contains(_selectedDayOfWeek))
                  ? _selectedDayOfWeek!
                  : (availableDays.isNotEmpty ? availableDays.first : null);

              final daySlots =
                  effectiveDay == null
                        ? teacherSlots
                        : teacherSlots
                              .where((s) => s.dayOfWeek == effectiveDay)
                              .toList(growable: false)
                    ..sort((a, b) => a.startTime.compareTo(b.startTime));

              return Stack(
                children: [
                  ListView(
                    padding: EdgeInsets.fromLTRB(
                      EngrewSpacing.lg,
                      EngrewSpacing.sm,
                      EngrewSpacing.lg,
                      hasSelection ? 168 : 64,
                    ),
                    children: [
                      // Quota Status / Zero-Quota Renewal Banner
                      if (remainingQuota <= 0) ...[
                        LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(EngrewSpacing.md),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: EngrewSpacing.sm),
                              Expanded(
                                child: Text(
                                  '0 credits left for $_selectedDuration-min sessions. Renew your package to book.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () {
                                  final msg = Uri.encodeComponent(
                                    'Hello Engrew, I would like to renew my package to book new lessons.',
                                  );
                                  launchUrl(
                                    Uri.parse(
                                      'https://wa.me/972547919168?text=$msg',
                                    ),
                                    mode: LaunchMode.externalApplication,
                                  );
                                },
                                child: const Text('Renew'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                      ],
                      // Booking Mode Toggle: One-Time vs Weekly Recurring
                      LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: EngrewRadii.pill,
                        padding: const EdgeInsets.all(4),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _isRecurring = false),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    color: !_isRecurring
                                        ? EngrewColors.teal600
                                        : Colors.transparent,
                                  ),
                                  child: Text(
                                    'One-Time Lesson',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: !_isRecurring
                                              ? Colors.white
                                              : null,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _isRecurring = true),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    color: _isRecurring
                                        ? EngrewColors.olive500
                                        : Colors.transparent,
                                  ),
                                  child: Text(
                                    'Weekly Recurring',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: _isRecurring
                                              ? Colors.white
                                              : null,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_isRecurring) ...[
                        const SizedBox(height: EngrewSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Repeat for: '),
                            for (final w in const [4, 8, 12])
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: ChoiceChip(
                                  label: Text('$w wks'),
                                  selected: _weeksCount == w,
                                  onSelected: (_) =>
                                      setState(() => _weeksCount = w),
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: EngrewSpacing.lg),

                      // STEP 1: Duration Segmented Pill
                      _StepHeader(
                        step: '1',
                        title: 'Lesson Duration',
                        icon: Icons.timer_outlined,
                      ),
                      const SizedBox(height: EngrewSpacing.sm),
                      LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: EngrewRadii.pill,
                        padding: const EdgeInsets.all(5),
                        child: Row(
                          children: [
                            for (final min in const [25, 40, 55])
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedDuration = min);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        EngrewRadii.pill,
                                      ),
                                      gradient: _selectedDuration == min
                                          ? const LinearGradient(
                                              colors: [
                                                EngrewColors.olive500,
                                                EngrewColors.teal700,
                                              ],
                                            )
                                          : null,
                                    ),
                                    child: Text(
                                      '$min min',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: _selectedDuration == min
                                                ? Colors.white
                                                : (isDark
                                                      ? Colors.white.withValues(
                                                          alpha: 0.72,
                                                        )
                                                      : EngrewColors.slate600),
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.xl),

                      if (slots.isEmpty)
                        LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 24,
                          padding: const EdgeInsets.all(EngrewSpacing.xxl),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.event_busy_rounded,
                                size: 42,
                                color: EngrewColors.teal400,
                              ),
                              const SizedBox(height: EngrewSpacing.sm),
                              Text(
                                l10n.noOpenSlots,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium,
                              ),
                            ],
                          ),
                        )
                      else ...[
                        // STEP 2: Choose Your Teacher (with REAL Photos!)
                        _StepHeader(
                          step: '2',
                          title: 'Choose Your Teacher',
                          icon: Icons.school_outlined,
                          trailing: Text(
                            '${teachers.length} available',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: const Color(0xFFF6DE96),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        SizedBox(
                          height: 156,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: teachers.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: EngrewSpacing.sm),
                            itemBuilder: (ctx, idx) {
                              final teacher = teachers[idx];
                              final selected = teacher.id == effectiveTeacherId;
                              return _TeacherPhotoCard(
                                teacher: teacher,
                                selected: selected,
                                apiOrigin: apiOrigin,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedTeacherId = teacher.id;
                                    _selectedDayOfWeek = null;
                                    _selectedSlot = null;
                                    _recurringSlots.clear();
                                  });
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.xl),

                        // STEP 3: Choose Day & Time (Israel Time)
                        _StepHeader(
                          step: '3',
                          title: 'Pick Day & Time',
                          icon: Icons.schedule_rounded,
                          trailing: Text(
                            'Israel Time (IST/IDT)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.58)
                                  : EngrewColors.slate400,
                            ),
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),

                        // Horizontal Day-of-Week pill selector
                        if (availableDays.isNotEmpty)
                          SizedBox(
                            height: 44,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: availableDays.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (ctx, idx) {
                                final day = availableDays[idx];
                                final isSelected = day == effectiveDay;
                                final count = teacherSlots
                                    .where((s) => s.dayOfWeek == day)
                                    .length;
                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _selectedDayOfWeek = day;
                                      _selectedSlot = null;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        EngrewRadii.pill,
                                      ),
                                      color: isSelected
                                          ? const Color(0xFFD4AF37)
                                                .withValues(alpha: 0.24)
                                          : (isDark
                                                ? Colors.white.withValues(
                                                    alpha: 0.08,
                                                  )
                                                : Colors.white.withValues(
                                                    alpha: 0.72,
                                                  )),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFD4AF37)
                                            : Colors.white.withValues(
                                                alpha: isDark ? 0.14 : 0.7,
                                              ),
                                        width: isSelected ? 1.4 : 1,
                                      ),
                                    ),
                                    child: Text(
                                      '${_shortDays[day]} ($count)',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: isSelected
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? const Color(0xFFF6DE96)
                                                : null,
                                          ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: EngrewSpacing.md),

                        // Clean 3-column Liquid Glass time-slot grid
                        LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 24,
                          padding: const EdgeInsets.all(EngrewSpacing.md),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: daySlots.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 10,
                                  crossAxisSpacing: 10,
                                  childAspectRatio: 2.15,
                                ),
                            itemBuilder: (ctx, idx) {
                              final slot = daySlots[idx];
                              final selected = _isRecurring
                                  ? _recurringSlots.any(
                                      (s) =>
                                          s.dayOfWeek == slot.dayOfWeek &&
                                          s.startTime == slot.startTime,
                                    )
                                  : _selectedSlot?.id == slot.id;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    if (_isRecurring) {
                                      final existsIdx = _recurringSlots
                                          .indexWhere(
                                            (s) =>
                                                s.dayOfWeek == slot.dayOfWeek &&
                                                s.startTime == slot.startTime,
                                          );
                                      if (existsIdx >= 0) {
                                        _recurringSlots.removeAt(existsIdx);
                                      } else if (_recurringSlots.length < 4) {
                                        _recurringSlots.add(slot);
                                      }
                                    } else {
                                      _selectedSlot = slot;
                                    }
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    gradient: selected
                                        ? const LinearGradient(
                                            colors: [
                                              EngrewColors.teal600,
                                              EngrewColors.teal800,
                                            ],
                                          )
                                        : null,
                                    color: selected
                                        ? null
                                        : (isDark
                                              ? Colors.white.withValues(
                                                  alpha: 0.07,
                                                )
                                              : Colors.white.withValues(
                                                  alpha: 0.78,
                                                )),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFFF6DE96)
                                          : Colors.white.withValues(
                                              alpha: isDark ? 0.14 : 0.7,
                                            ),
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Text(
                                    IsraelTime.formatSlot12h(slot.startTime),
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: selected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: selected
                                              ? const Color(0xFFF6DE96)
                                              : null,
                                        ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Sticky Liquid Glass Confirmation Bar
                  if (hasSelection)
                    Positioned(
                      left: EngrewSpacing.md,
                      right: EngrewSpacing.md,
                      bottom:
                          (MediaQuery.viewPaddingOf(context).bottom > 0
                              ? MediaQuery.viewPaddingOf(context).bottom
                              : 12) +
                          4,
                      child: LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 26,
                        padding: const EdgeInsets.all(EngrewSpacing.md),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xFFF6DE96),
                                        Color(0xFFD4AF37),
                                      ],
                                    ),
                                  ),
                                  child: EngrewAdaptiveImage(
                                    src:
                                        (_isRecurring
                                                ? _recurringSlots.first
                                                : _selectedSlot!)
                                            .teacherAvatarUrl,
                                    size: 40,
                                    apiOrigin: apiOrigin,
                                    fallbackName:
                                        (_isRecurring
                                                ? _recurringSlots.first
                                                : _selectedSlot!)
                                            .teacherName,
                                  ),
                                ),
                                const SizedBox(width: EngrewSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (_isRecurring
                                                ? _recurringSlots.first
                                                : _selectedSlot!)
                                            .teacherName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Text(
                                        _isRecurring
                                            ? '${_recurringSlots.length} weekly slot(s) × $_weeksCount wks · $_selectedDuration min'
                                            : '${_shortDays[_selectedSlot!.dayOfWeek.clamp(0, 6)]} · '
                                                  '${IsraelTime.formatSlot12h(_selectedSlot!.startTime)} · '
                                                  '$_selectedDuration min',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: EngrewColors.goldText(
                                                theme.brightness,
                                              ),
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: EngrewSpacing.sm),
                            EngrewButton(
                              label: l10n.confirm,
                              icon: Icons.event_available_rounded,
                              variant: EngrewButtonVariant.accent,
                              isLoading: _submitting,
                              onPressed: () =>
                                  _confirmBooking(activeBalance?.sessionTypeId),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TeacherSummary {
  const _TeacherSummary({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.slotCount,
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final int slotCount;

  _TeacherSummary copyWith({int? slotCount, String? avatarUrl}) {
    return _TeacherSummary(
      id: id,
      name: name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      slotCount: slotCount ?? this.slotCount,
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.step,
    required this.title,
    required this.icon,
    this.trailing,
  });

  final String step;
  final String title;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFFF6DE96), Color(0xFFD4AF37)],
            ),
          ),
          child: Text(
            step,
            style: theme.textTheme.labelSmall?.copyWith(
              color: const Color(0xFF04222D),
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 18, color: EngrewColors.teal400),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _TeacherPhotoCard extends StatelessWidget {
  const _TeacherPhotoCard({
    required this.teacher,
    required this.selected,
    required this.apiOrigin,
    required this.onTap,
  });

  final _TeacherSummary teacher;
  final bool selected;
  final String apiOrigin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 128,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: selected
                ? [
                    EngrewColors.teal700.withValues(alpha: 0.72),
                    EngrewColors.teal900.withValues(alpha: 0.85),
                  ]
                : (isDark
                      ? [
                          Colors.white.withValues(alpha: 0.10),
                          Colors.white.withValues(alpha: 0.04),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.86),
                          Colors.white.withValues(alpha: 0.62),
                        ]),
          ),
          border: Border.all(
            color: selected
                ? const Color(0xFFF6DE96)
                : Colors.white.withValues(alpha: isDark ? 0.15 : 0.75),
            width: selected ? 1.8 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.24),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: selected
                    ? const LinearGradient(
                        colors: [Color(0xFFF6DE96), Color(0xFFD4AF37)],
                      )
                    : null,
                border: selected
                    ? null
                    : Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
              ),
              child: EngrewAdaptiveImage(
                src: teacher.avatarUrl,
                size: 62,
                apiOrigin: apiOrigin,
                fallbackName: teacher.name,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              teacher.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : null,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${teacher.slotCount} slots',
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected
                    ? const Color(0xFFF6DE96)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.58)
                          : EngrewColors.slate400),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
