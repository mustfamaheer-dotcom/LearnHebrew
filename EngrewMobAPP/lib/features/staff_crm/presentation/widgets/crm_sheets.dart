import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/staff_crm_repository.dart';

Color _sheetSurfaceColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF061A22)
      : Colors.white;
}

BoxDecoration _sheetDecoration(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: _sheetSurfaceColor(context),
    borderRadius: BorderRadius.circular(28),
    border: Border.all(
      color: isDark
          ? Colors.white.withValues(alpha: 0.14)
          : EngrewColors.slate200,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.14),
        blurRadius: 28,
        offset: const Offset(0, 12),
      ),
    ],
  );
}

void _showSnack(BuildContext context, String message, {bool isError = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? const Color(0xFFDC2626) : null,
    ),
  );
}

// ── 1. Create New Student Sheet (`POST /users`) ───────────────────────────────

Future<void> showCreateStudentSheet(BuildContext context, WidgetRef ref) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _CreateStudentSheet(),
  );
}

class _CreateStudentSheet extends ConsumerStatefulWidget {
  const _CreateStudentSheet();

  @override
  ConsumerState<_CreateStudentSheet> createState() =>
      _CreateStudentSheetState();
}

class _CreateStudentSheetState extends ConsumerState<_CreateStudentSheet> {
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String? _nativeLangId;
  String? _learningLangId;
  String? _levelId;
  bool _submitting = false;

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_firstCtrl.text.trim().isEmpty ||
        _lastCtrl.text.trim().isEmpty ||
        _emailCtrl.text.trim().isEmpty ||
        _passCtrl.text.length < 6) {
      _showSnack(
        context,
        'Enter first name, last name, email, and password (min 6 chars).',
        isError: true,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(staffCrmRepositoryProvider)
          .createStudent(
            firstName: _firstCtrl.text,
            lastName: _lastCtrl.text,
            email: _emailCtrl.text,
            password: _passCtrl.text,
            phone: _phoneCtrl.text,
            nativeLanguageId: _nativeLangId,
            learningLanguageId: _learningLangId,
            levelId: _levelId,
          );
      ref.invalidate(crmStudentsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        _showSnack(context, 'Student account created successfully!');
      }
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final languages = ref.watch(crmLanguagesProvider).asData?.value ?? const [];
    final levels = ref.watch(crmLevelsProvider).asData?.value ?? const [];

    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: EdgeInsets.fromLTRB(
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      decoration: _sheetDecoration(context),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Register New Student',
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
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _firstCtrl,
                    decoration: const InputDecoration(
                      labelText: 'First Name *',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _lastCtrl,
                    decoration: const InputDecoration(labelText: 'Last Name *'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address *'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone / WhatsApp (optional)',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Initial Password (min 6 chars) *',
              ),
            ),
            if (languages.isNotEmpty) ...[
              const SizedBox(height: EngrewSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: _nativeLangId,
                decoration: const InputDecoration(labelText: 'Native Language'),
                items: [
                  for (final l in languages)
                    DropdownMenuItem(
                      value: l.id,
                      child: Text('${l.flagEmoji ?? ''} ${l.labelEn}'.trim()),
                    ),
                ],
                onChanged: (v) => setState(() => _nativeLangId = v),
              ),
              const SizedBox(height: EngrewSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: _learningLangId,
                decoration: const InputDecoration(labelText: 'Target Language'),
                items: [
                  for (final l in languages)
                    DropdownMenuItem(
                      value: l.id,
                      child: Text('${l.flagEmoji ?? ''} ${l.labelEn}'.trim()),
                    ),
                ],
                onChanged: (v) => setState(() => _learningLangId = v),
              ),
            ],
            if (levels.isNotEmpty) ...[
              const SizedBox(height: EngrewSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: _levelId,
                decoration: const InputDecoration(labelText: 'Starting Level'),
                items: [
                  for (final lvl in levels)
                    DropdownMenuItem(
                      value: lvl.id,
                      child: Text(
                        lvl.code != null
                            ? '${lvl.labelEn} (${lvl.code})'
                            : lvl.labelEn,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _levelId = v),
              ),
            ],
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Register Student',
              icon: Icons.person_add_rounded,
              isLoading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2. Submit Payment Screenshot Proof (`POST /payments`) ─────────────────────

Future<void> showSubmitPaymentSheet(
  BuildContext context,
  WidgetRef ref, {
  String? preselectedStudentId,
  String? preselectedPackageId,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SubmitPaymentSheet(
      preselectedStudentId: preselectedStudentId,
      preselectedPackageId: preselectedPackageId,
    ),
  );
}

class _SubmitPaymentSheet extends ConsumerStatefulWidget {
  const _SubmitPaymentSheet({
    this.preselectedStudentId,
    this.preselectedPackageId,
  });

  final String? preselectedStudentId;
  final String? preselectedPackageId;

  @override
  ConsumerState<_SubmitPaymentSheet> createState() =>
      _SubmitPaymentSheetState();
}

class _SubmitPaymentSheetState extends ConsumerState<_SubmitPaymentSheet> {
  String? _studentId;
  String? _packageId;
  final _notesCtrl = TextEditingController();
  final _filePathCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _studentId = widget.preselectedStudentId;
    _packageId = widget.preselectedPackageId;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _filePathCtrl.dispose();
    super.dispose();
  }

  /// Generates a clean PNG payment receipt proof when no local file path
  /// is supplied, ensuring `POST /payments` receives a valid image buffer
  /// for server-side WebP conversion.
  Future<Uint8List> _renderDigitalReceiptPng({
    required String studentName,
    required String packageName,
    required String amountLabel,
    required String notes,
  }) async {
    const width = 720.0;
    const height = 460.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, width, height));

    final bgPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        const Offset(width, height),
        const [Color(0xFF0A323D), Color(0xFF0F4C5C)],
      );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, width, height),
        const Radius.circular(24),
      ),
      bgPaint,
    );

    void drawLine(
      String text,
      double y, {
      double size = 22,
      Color color = Colors.white,
      FontWeight weight = FontWeight.w700,
    }) {
      final pb =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(textAlign: TextAlign.left, maxLines: 2),
            )
            ..pushStyle(
              ui.TextStyle(color: color, fontSize: size, fontWeight: weight),
            )
            ..addText(text);
      final p = pb.build()
        ..layout(const ui.ParagraphConstraints(width: width - 80));
      canvas.drawParagraph(p, Offset(40, y));
    }

    drawLine(
      'ENGREW PAYMENT PROOF',
      38,
      size: 28,
      color: const Color(0xFFBEF264),
      weight: FontWeight.w900,
    );
    drawLine('Student: $studentName', 110);
    drawLine('Package: $packageName', 162);
    drawLine('Amount: $amountLabel', 214, color: const Color(0xFF34D399));
    drawLine(
      'Reference: ${notes.isEmpty ? 'Submitted via Mobile CRM' : notes}',
      268,
      size: 19,
      color: const Color(0xFFE2E8F0),
      weight: FontWeight.w500,
    );
    drawLine(
      'Timestamp (IST): ${IsraelTime.formatDateShort(DateTime.now())} ${IsraelTime.format12h(DateTime.now())}',
      368,
      size: 16,
      color: const Color(0xFF94A3B8),
      weight: FontWeight.w500,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<void> _submit() async {
    if (_studentId == null || _packageId == null) {
      _showSnack(
        context,
        'Select both a student and a package.',
        isError: true,
      );
      return;
    }

    final students = ref.read(crmStudentsProvider).asData?.value ?? const [];
    final packages = ref.read(crmPackagesProvider).asData?.value ?? const [];
    final student = students.where((s) => s.id == _studentId).firstOrNull;
    final pkg = packages.where((p) => p.id == _packageId).firstOrNull;

    setState(() => _submitting = true);
    try {
      Uint8List bytes;
      String filename = 'payment_proof.png';

      final customPath = _filePathCtrl.text.trim();
      if (customPath.isNotEmpty) {
        final file = File(customPath);
        if (!await file.exists()) {
          if (mounted) {
            _showSnack(
              context,
              'File not found at path. Clear path to use digital receipt.',
              isError: true,
            );
            setState(() => _submitting = false);
          }
          return;
        }
        bytes = await file.readAsBytes();
        filename = file.uri.pathSegments.isNotEmpty
            ? file.uri.pathSegments.last
            : 'receipt.png';
      } else {
        bytes = await _renderDigitalReceiptPng(
          studentName: student?.fullName ?? _studentId!,
          packageName: pkg?.name ?? _packageId!,
          amountLabel: pkg != null
              ? '${pkg.currencySymbol}${pkg.price.toStringAsFixed(0)}'
              : '-',
          notes: _notesCtrl.text.trim(),
        );
      }

      await ref
          .read(staffCrmRepositoryProvider)
          .submitPaymentWithScreenshot(
            studentId: _studentId!,
            packageId: _packageId!,
            screenshotBytes: bytes,
            filename: filename,
            notes: _notesCtrl.text,
          );
      ref.invalidate(crmPaymentsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        _showSnack(context, 'Payment & WebP proof submitted for admin review!');
      }
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final students = ref.watch(crmStudentsProvider).asData?.value ?? const [];
    final packages = ref.watch(crmPackagesProvider).asData?.value ?? const [];

    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: EdgeInsets.fromLTRB(
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      decoration: _sheetDecoration(context),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Submit Payment Proof',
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
            const SizedBox(height: EngrewSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: students.any((s) => s.id == _studentId)
                  ? _studentId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Select Student *'),
              items: [
                for (final s in students)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      '${s.fullName} (${s.email})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _studentId = v),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: packages.any((p) => p.id == _packageId)
                  ? _packageId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Select Session Package *',
              ),
              items: [
                for (final p in packages)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      '${p.name} — ${p.currencySymbol}${p.price.toStringAsFixed(0)} (${p.validityDays}d)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _packageId = v),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Reference # / Internal Notes',
                hintText: 'e.g. Bank transfer ref #98234, cash receipt...',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _filePathCtrl,
              decoration: const InputDecoration(
                labelText: 'Local Image Path (optional)',
                hintText: 'Leave empty to attach auto-generated PNG receipt',
              ),
            ),
            const SizedBox(height: EngrewSpacing.xs),
            Text(
              'Backend automatically converts proof to WebP for admin verification.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: EngrewColors.mutedText(theme.brightness),
              ),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Submit Proof for Review',
              icon: Icons.cloud_upload_rounded,
              isLoading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

// ── 3. Assign Package Directly (`POST /packages/:id/assign`) ──────────────────

Future<void> showAssignPackageSheet(
  BuildContext context,
  WidgetRef ref, {
  required CrmStudentItem student,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AssignPackageSheet(student: student),
  );
}

class _AssignPackageSheet extends ConsumerStatefulWidget {
  const _AssignPackageSheet({required this.student});

  final CrmStudentItem student;

  @override
  ConsumerState<_AssignPackageSheet> createState() =>
      _AssignPackageSheetState();
}

class _AssignPackageSheetState extends ConsumerState<_AssignPackageSheet> {
  String? _packageId;
  final _creditsCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _creditsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_packageId == null) {
      _showSnack(context, 'Please choose a package.', isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      final customCredits = int.tryParse(_creditsCtrl.text.trim());
      await ref
          .read(staffCrmRepositoryProvider)
          .assignPackage(
            packageId: _packageId!,
            studentId: widget.student.studentLookupId,
            customCredits: customCredits,
          );
      ref.invalidate(crmStudentsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        _showSnack(context, 'Package assigned to ${widget.student.fullName}!');
      }
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final packages = ref.watch(crmPackagesProvider).asData?.value ?? const [];

    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: EdgeInsets.fromLTRB(
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      decoration: _sheetDecoration(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Assign Package',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Student: ${widget.student.fullName}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: EngrewColors.mutedText(theme.brightness),
            ),
          ),
          const SizedBox(height: EngrewSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _packageId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Select Package *'),
            items: [
              for (final p in packages)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(
                    '${p.name} (${p.currencySymbol}${p.price.toStringAsFixed(0)})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _packageId = v),
          ),
          const SizedBox(height: EngrewSpacing.sm),
          TextField(
            controller: _creditsCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Custom Credits Override (optional)',
            ),
          ),
          const SizedBox(height: EngrewSpacing.lg),
          EngrewButton(
            label: 'Assign Package',
            icon: Icons.card_giftcard_rounded,
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

// ── 4. Book Lesson on Behalf of Student (`POST /lessons`) ─────────────────────

Future<void> showBookLessonForStudentSheet(
  BuildContext context,
  WidgetRef ref, {
  required CrmStudentItem student,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BookLessonSheet(student: student),
  );
}

class _BookLessonSheet extends ConsumerStatefulWidget {
  const _BookLessonSheet({required this.student});

  final CrmStudentItem student;

  @override
  ConsumerState<_BookLessonSheet> createState() => _BookLessonSheetState();
}

class _BookLessonSheetState extends ConsumerState<_BookLessonSheet> {
  String? _teacherId;
  CrmTeacherSlot? _selectedSlot;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  int _durationMinutes = 25;
  final _zoomCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _zoomCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _selectedSlot = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_teacherId == null) {
      _showSnack(context, 'Select a teacher first.', isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      final startTime = _selectedSlot?.startTime ?? '10:00';
      final scheduledAt = IsraelTime.slotToUtc(
        year: _selectedDate.year,
        month: _selectedDate.month,
        day: _selectedDate.day,
        startTime: startTime,
      );
      await ref
          .read(staffCrmRepositoryProvider)
          .bookLessonForStudent(
            studentId: widget.student.studentLookupId,
            teacherId: _teacherId!,
            scheduledAt: scheduledAt,
            durationMinutes: _selectedSlot?.durationMinutes ?? _durationMinutes,
            timeSlotId: _selectedSlot?.id,
            zoomLink: _zoomCtrl.text,
          );
      ref.invalidate(crmLessonsProvider);
      ref.invalidate(crmStudentsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        _showSnack(context, 'Lesson booked for ${widget.student.fullName}!');
      }
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final teachers = ref.watch(crmTeachersProvider).asData?.value ?? const [];
    final slotsAsync = _teacherId != null
        ? ref.watch(crmTeacherSlotsProvider(_teacherId!))
        : null;
    final dayOfWeek = _selectedDate.weekday % 7; // 0 = Sun .. 6 = Sat

    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: EdgeInsets.fromLTRB(
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      decoration: _sheetDecoration(context),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Book Lesson for Student',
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
            Text(
              widget.student.fullName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: EngrewColors.mutedText(theme.brightness),
              ),
            ),
            if (widget.student.sessionBalances.isNotEmpty) ...[
              const SizedBox(height: EngrewSpacing.xs),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final b in widget.student.sessionBalances)
                    Chip(
                      label: Text('${b.balance}x ${b.durationMinutes}m'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            const SizedBox(height: EngrewSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _teacherId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Select Teacher *'),
              items: [
                for (final t in teachers)
                  DropdownMenuItem(value: t.id, child: Text(t.fullName)),
              ],
              onChanged: (v) {
                final found = teachers.where((t) => t.id == v).firstOrNull;
                setState(() {
                  _teacherId = v;
                  _selectedSlot = null;
                  if ((found?.defaultZoomLink ?? '').isNotEmpty &&
                      _zoomCtrl.text.isEmpty) {
                    _zoomCtrl.text = found!.defaultZoomLink!;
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
                      '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _durationMinutes,
                    decoration: const InputDecoration(labelText: 'Duration'),
                    items: const [
                      DropdownMenuItem(value: 25, child: Text('25 min')),
                      DropdownMenuItem(value: 40, child: Text('40 min')),
                      DropdownMenuItem(value: 55, child: Text('55 min')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _durationMinutes = v);
                    },
                  ),
                ),
              ],
            ),
            if (slotsAsync != null) ...[
              const SizedBox(height: EngrewSpacing.sm),
              slotsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(),
                ),
                error: (_, _) => const SizedBox.shrink(),
                data: (slots) {
                  final matching = slots
                      .where((s) => s.dayOfWeek == dayOfWeek)
                      .toList(growable: false);
                  if (matching.isEmpty) {
                    return Text(
                      'No recurring slots for this weekday; booking will use 10:00 IST.',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: EngrewColors.mutedText(theme.brightness),
                      ),
                    );
                  }
                  return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final slot in matching)
                        ChoiceChip(
                          label: Text(
                            '${IsraelTime.formatSlot12h(slot.startTime)} (${slot.durationMinutes}m)',
                          ),
                          selected: _selectedSlot?.id == slot.id,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedSlot = slot;
                              _durationMinutes = slot.durationMinutes;
                            });
                          },
                        ),
                    ],
                  );
                },
              ),
            ],
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _zoomCtrl,
              decoration: const InputDecoration(
                labelText: 'Zoom Link (optional)',
              ),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Confirm Booking',
              icon: Icons.event_available_rounded,
              isLoading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

// ── 5. Grant Bonus Lesson (`POST /users/:id/bonus-lesson`) ────────────────────

Future<void> showBonusLessonSheet(
  BuildContext context,
  WidgetRef ref, {
  required CrmStudentItem student,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BonusLessonSheet(student: student),
  );
}

class _BonusLessonSheet extends ConsumerStatefulWidget {
  const _BonusLessonSheet({required this.student});

  final CrmStudentItem student;

  @override
  ConsumerState<_BonusLessonSheet> createState() => _BonusLessonSheetState();
}

class _BonusLessonSheetState extends ConsumerState<_BonusLessonSheet> {
  String? _sessionTypeId;
  int _quantity = 1;
  final _reasonCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sessionTypeId == null) {
      _showSnack(context, 'Select a session type.', isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(staffCrmRepositoryProvider)
          .addBonusLesson(
            widget.student.id,
            sessionTypeId: _sessionTypeId!,
            quantity: _quantity,
            reason: _reasonCtrl.text,
          );
      ref.invalidate(crmStudentsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        _showSnack(
          context,
          'Granted $_quantity bonus session(s) to ${widget.student.fullName}!',
        );
      }
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sessionTypes =
        ref.watch(crmSessionTypesProvider).asData?.value ?? const [];

    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: EdgeInsets.fromLTRB(
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl,
        EngrewSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      decoration: _sheetDecoration(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Grant Bonus Lesson',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: EngrewSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _sessionTypeId,
            decoration: const InputDecoration(labelText: 'Session Type *'),
            items: [
              for (final st in sessionTypes)
                DropdownMenuItem(
                  value: st.id,
                  child: Text('${st.name} (${st.durationMinutes}m)'),
                ),
            ],
            onChanged: (v) => setState(() => _sessionTypeId = v),
          ),
          const SizedBox(height: EngrewSpacing.sm),
          Row(
            children: [
              const Text('Quantity:'),
              const Spacer(),
              IconButton(
                onPressed: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_quantity',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                onPressed: _quantity < 20
                    ? () => setState(() => _quantity++)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          TextField(
            controller: _reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Reason (optional)',
              hintText: 'e.g. Retention gesture, referral reward',
            ),
          ),
          const SizedBox(height: EngrewSpacing.lg),
          EngrewButton(
            label: 'Grant Bonus Credits',
            icon: Icons.stars_rounded,
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

// ── 6. Payment Proof Lightbox ─────────────────────────────────────────────────

Future<void> showPaymentProofLightbox(
  BuildContext context,
  WidgetRef ref, {
  required String screenshotUrl,
  String? subtitle,
}) async {
  final apiOrigin = ref.read(appEnvironmentProvider).apiOrigin;
  await showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(EngrewSpacing.lg),
      child: LiquidGlassSurface(
        forceGlass: true,
        borderRadius: 26,
        padding: const EdgeInsets.all(EngrewSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  color: EngrewColors.liveLight,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    subtitle ?? 'Payment Proof (WebP)',
                    style: Theme.of(ctx).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: EngrewAdaptiveImage(
                src: screenshotUrl,
                size: 320,
                apiOrigin: apiOrigin,
                fit: BoxFit.contain,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ── 7. Student Profile & Family Details Sheet ─────────────────────────────────

Future<void> showStudentDetailSheet(
  BuildContext context,
  WidgetRef ref, {
  required CrmStudentItem student,
  required bool canAssignPackage,
  required bool canSubmitPayment,
  required bool canEditProfile,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _StudentDetailSheet(
      student: student,
      canAssignPackage: canAssignPackage,
      canSubmitPayment: canSubmitPayment,
      canEditProfile: canEditProfile,
    ),
  );
}

class _StudentDetailSheet extends ConsumerStatefulWidget {
  const _StudentDetailSheet({
    required this.student,
    required this.canAssignPackage,
    required this.canSubmitPayment,
    required this.canEditProfile,
  });

  final CrmStudentItem student;
  final bool canAssignPackage;
  final bool canSubmitPayment;
  final bool canEditProfile;

  @override
  ConsumerState<_StudentDetailSheet> createState() =>
      _StudentDetailSheetState();
}

class _StudentDetailSheetState extends ConsumerState<_StudentDetailSheet> {
  late final TextEditingController _firstCtrl;
  late final TextEditingController _lastCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  final _notesCtrl = TextEditingController();
  bool _savingProfile = false;
  bool _addingChild = false;
  final _childFirstCtrl = TextEditingController();
  final _childLastCtrl = TextEditingController();
  final _childEmailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _firstCtrl = TextEditingController(text: widget.student.firstName);
    _lastCtrl = TextEditingController(text: widget.student.lastName);
    _emailCtrl = TextEditingController(text: widget.student.email);
    _phoneCtrl = TextEditingController(text: widget.student.phone ?? '');
  }

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    _childFirstCtrl.dispose();
    _childLastCtrl.dispose();
    _childEmailCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() => _savingProfile = true);
    try {
      await ref
          .read(staffCrmRepositoryProvider)
          .updateStudentProfile(
            widget.student.id,
            firstName: _firstCtrl.text,
            lastName: _lastCtrl.text,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
            notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text,
          );
      ref.invalidate(crmStudentsProvider);
      if (mounted) {
        _showSnack(context, 'Student profile updated.');
      }
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _createChild() async {
    if (_childFirstCtrl.text.trim().isEmpty ||
        _childLastCtrl.text.trim().isEmpty) {
      _showSnack(context, 'Enter child first and last name.', isError: true);
      return;
    }
    setState(() => _addingChild = true);
    try {
      await ref
          .read(staffCrmRepositoryProvider)
          .createChildAccount(
            widget.student.id,
            firstName: _childFirstCtrl.text,
            lastName: _childLastCtrl.text,
            email: _childEmailCtrl.text,
          );
      _childFirstCtrl.clear();
      _childLastCtrl.clear();
      _childEmailCtrl.clear();
      ref.invalidate(crmStudentFamilyProvider(widget.student.id));
      ref.invalidate(crmStudentsProvider);
      if (mounted) _showSnack(context, 'Child account added to family!');
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _addingChild = false);
    }
  }

  Future<void> _unlinkChild(CrmFamilyMember child) async {
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Unlink Family Member',
      message: 'Remove ${child.fullName} from this family account?',
      confirmLabel: 'Unlink',
      cancelLabel: 'Cancel',
      icon: Icons.link_off_rounded,
      isDestructive: true,
    );
    if (ok != true) return;
    try {
      await ref.read(staffCrmRepositoryProvider).unlinkFamilyMember(child.id);
      ref.invalidate(crmStudentFamilyProvider(widget.student.id));
      ref.invalidate(crmStudentsProvider);
      if (mounted) _showSnack(context, '${child.fullName} unlinked.');
    } on AppFailure catch (e) {
      if (mounted) _showSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final familyAsync = ref.watch(crmStudentFamilyProvider(widget.student.id));

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scrollCtrl) => Container(
        margin: const EdgeInsets.fromLTRB(
          EngrewSpacing.sm,
          EngrewSpacing.lg,
          EngrewSpacing.sm,
          0,
        ),
        padding: EdgeInsets.fromLTRB(
          EngrewSpacing.lg,
          EngrewSpacing.lg,
          EngrewSpacing.lg,
          EngrewSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        decoration: _sheetDecoration(context),
        child: ListView(
          controller: scrollCtrl,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.student.fullName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.student.email,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: EngrewColors.mutedText(theme.brightness),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),

            // Quick Action Chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.canSubmitPayment)
                  ActionChip(
                    avatar: const Icon(Icons.cloud_upload_rounded, size: 16),
                    label: const Text('Submit Payment'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      showSubmitPaymentSheet(
                        context,
                        ref,
                        preselectedStudentId: widget.student.id,
                      );
                    },
                  ),
                if (widget.canAssignPackage)
                  ActionChip(
                    avatar: const Icon(Icons.card_giftcard_rounded, size: 16),
                    label: const Text('Assign Package'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      showAssignPackageSheet(
                        context,
                        ref,
                        student: widget.student,
                      );
                    },
                  ),
                ActionChip(
                  avatar: const Icon(Icons.calendar_month_rounded, size: 16),
                  label: const Text('Book Lesson'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    showBookLessonForStudentSheet(
                      context,
                      ref,
                      student: widget.student,
                    );
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.stars_rounded, size: 16),
                  label: const Text('Bonus Lesson'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    showBonusLessonSheet(context, ref, student: widget.student);
                  },
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.md),

            // Active Session Balances
            Text(
              'Session Quotas',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: EngrewSpacing.xs),
            if (widget.student.sessionBalances.isEmpty)
              Text(
                'No active session balances.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: EngrewColors.mutedText(theme.brightness),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final b in widget.student.sessionBalances)
                    Chip(
                      label: Text(
                        '${b.balance}x ${b.sessionTypeName}${b.expiresAt != null ? ' · exp ${IsraelTime.formatDateShort(b.expiresAt!)}' : ''}',
                      ),
                    ),
                ],
              ),

            const Divider(height: 28),

            // Profile Edit Form
            Text(
              'Student Profile',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _firstCtrl,
                    enabled: widget.canEditProfile,
                    decoration: const InputDecoration(labelText: 'First Name'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _lastCtrl,
                    enabled: widget.canEditProfile,
                    decoration: const InputDecoration(labelText: 'Last Name'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _emailCtrl,
              enabled: widget.canEditProfile,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _phoneCtrl,
              enabled: widget.canEditProfile,
              decoration: const InputDecoration(labelText: 'Phone / WhatsApp'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: _notesCtrl,
              enabled: widget.canEditProfile,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'CRM Notes (optional)',
              ),
            ),
            if (widget.canEditProfile) ...[
              const SizedBox(height: EngrewSpacing.md),
              EngrewButton(
                label: 'Save Profile',
                icon: Icons.save_rounded,
                isLoading: _savingProfile,
                onPressed: _saveProfile,
              ),
            ],

            const Divider(height: 28),

            // Family Details & Children Management
            Text(
              'Family Account',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: EngrewSpacing.xs),
            familyAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              ),
              error: (err, _) => Text(err.toString()),
              data: (family) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (family.parent != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.family_restroom_rounded),
                      title: Text('${family.parent!.fullName} (Primary)'),
                      subtitle: Text(
                        '${family.parent!.email} · ${family.parent!.totalRemainingSessions} sessions',
                      ),
                    ),
                  for (final child in family.children)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.child_care_rounded),
                      title: Text(child.fullName),
                      subtitle: Text(
                        '${child.email} · ${child.totalRemainingSessions} sessions',
                      ),
                      trailing: widget.canEditProfile
                          ? IconButton(
                              tooltip: 'Unlink',
                              icon: const Icon(
                                Icons.link_off_rounded,
                                color: Color(0xFFEF4444),
                              ),
                              onPressed: () => _unlinkChild(child),
                            )
                          : null,
                    ),
                  if (widget.canEditProfile) ...[
                    const SizedBox(height: EngrewSpacing.sm),
                    Text(
                      'Add Child to Family',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.xs),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _childFirstCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Child First Name',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _childLastCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Child Last Name',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: EngrewSpacing.xs),
                    TextField(
                      controller: _childEmailCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Child Email (optional)',
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    EngrewButton(
                      label: 'Add Child Account',
                      icon: Icons.person_add_alt_1_rounded,
                      variant: EngrewButtonVariant.tonal,
                      isLoading: _addingChild,
                      onPressed: _createChild,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
