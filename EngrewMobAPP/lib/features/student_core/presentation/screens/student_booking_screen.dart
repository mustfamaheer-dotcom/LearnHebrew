import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../domain/entities/student_models.dart';
import '../providers/student_core_providers.dart';

/// 3-Step 1-on-1 Lesson Booking Wizard (`S13`) anchored strictly to
/// `Asia/Jerusalem` (IST/IDT) with `409 Conflict` slot-collision recovery.
class StudentBookingScreen extends ConsumerStatefulWidget {
  const StudentBookingScreen({super.key});

  @override
  ConsumerState<StudentBookingScreen> createState() =>
      _StudentBookingScreenState();
}

class _StudentBookingScreenState extends ConsumerState<StudentBookingScreen> {
  int _selectedDuration = 25;
  TeacherOpenSlot? _selectedSlot;
  bool _submitting = false;

  Future<void> _confirmBooking() async {
    final authState = ref.read(authControllerProvider);
    final slot = _selectedSlot;
    if (authState is! AuthAuthenticated || slot == null) return;

    final nowIsrael = IsraelTime.now();
    final targetDate = slot.date ?? nowIsrael.add(const Duration(days: 1));
    final scheduledUtc = IsraelTime.slotToUtc(
      year: targetDate.year,
      month: targetDate.month,
      day: targetDate.day,
      startTime: slot.startTime,
    );

    setState(() => _submitting = true);
    try {
      await ref
          .read(studentCoreRepositoryProvider)
          .bookOneTimeLesson(
            studentId: authState.user.studentLookupId,
            teacherId: slot.teacherId,
            scheduledAtUtc: scheduledUtc,
            durationMinutes: _selectedDuration,
            timeSlotId: slot.id,
          );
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
        setState(() => _selectedSlot = null);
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final slotsAsync = ref.watch(openTeacherSlotsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookingWizardTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          EngrewSpacing.lg,
          EngrewSpacing.md,
          EngrewSpacing.lg,
          120,
        ),
        children: [
          Text(l10n.stepSelectDuration, style: theme.textTheme.titleMedium),
          const SizedBox(height: EngrewSpacing.sm),
          Wrap(
            spacing: EngrewSpacing.sm,
            children: [
              for (final minutes in const [25, 40, 55])
                ChoiceChip(
                  label: Text('$minutes min'),
                  selected: _selectedDuration == minutes,
                  onSelected: (_) =>
                      setState(() => _selectedDuration = minutes),
                ),
            ],
          ),
          const SizedBox(height: EngrewSpacing.xl),
          Text(l10n.stepSelectSlot, style: theme.textTheme.titleMedium),
          const SizedBox(height: EngrewSpacing.sm),
          slotsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Text(err.toString()),
            data: (slots) {
              if (slots.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(EngrewSpacing.lg),
                    child: Text(
                      l10n.noOpenSlots,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final slot in slots.take(25))
                    Padding(
                      padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                      child: Card(
                        color: _selectedSlot?.id == slot.id
                            ? theme.colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          title: Text(
                            slot.teacherName,
                            style: theme.textTheme.titleMedium,
                          ),
                          subtitle: Text(
                            '${IsraelTime.formatSlot12h(slot.startTime)} · '
                            '${slot.date != null ? IsraelTime.formatDateShort(slot.date!) : 'Recurring'}',
                          ),
                          trailing: _selectedSlot?.id == slot.id
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: theme.colorScheme.primary,
                                )
                              : const Icon(Icons.radio_button_unchecked),
                          onTap: () => setState(() => _selectedSlot = slot),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: EngrewSpacing.xl),
          Text(l10n.stepConfirmBooking, style: theme.textTheme.titleMedium),
          const SizedBox(height: EngrewSpacing.sm),
          EngrewButton(
            label: l10n.confirm,
            icon: Icons.check_rounded,
            isLoading: _submitting,
            onPressed: _selectedSlot == null ? null : _confirmBooking,
          ),
        ],
      ),
    );
  }
}
