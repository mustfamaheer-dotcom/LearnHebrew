import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/api_error_parser.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../../shared/widgets/engrew_button.dart';

const _weekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// Full-parity **Liquid Glass** Admin Teachers Weekly Calendar & Slot Manager
/// mirroring `frontend/src/components/admin/TeachersCalendarTab.tsx`.
class AdminTeachersCalendarScreen extends ConsumerStatefulWidget {
  const AdminTeachersCalendarScreen({super.key});

  @override
  ConsumerState<AdminTeachersCalendarScreen> createState() =>
      _AdminTeachersCalendarScreenState();
}

class _AdminTeachersCalendarScreenState
    extends ConsumerState<AdminTeachersCalendarScreen> {
  List<Map<String, dynamic>> _teachers = const [];
  List<Map<String, dynamic>> _students = const [];
  List<Map<String, dynamic>> _slots = const [];
  List<Map<String, dynamic>> _lessons = const [];

  String? _selectedTeacherId;
  int _selectedDay = DateTime.now().weekday % 7; // 0=Sun..6=Sat
  bool _loadingTeachers = true;
  bool _loadingCalendar = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  final Map<
    String,
    ({List<Map<String, dynamic>> slots, List<Map<String, dynamic>> lessons})
  >
  _calendarCache = {};

  Future<void> _loadInitial({bool forceRefresh = false}) async {
    setState(() {
      _loadingTeachers = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final res = await dio.get<Map<String, dynamic>>(ApiEndpoints.teachers);
      final rawTeachers = res.data is Map<String, dynamic>
          ? res.data!['teachers']
          : null;
      final teachers = rawTeachers is List
          ? rawTeachers.whereType<Map<String, dynamic>>().toList(
              growable: false,
            )
          : const <Map<String, dynamic>>[];

      final activeId =
          (_selectedTeacherId != null &&
              teachers.any((t) => '${t['id']}' == _selectedTeacherId))
          ? _selectedTeacherId
          : (teachers.isNotEmpty ? '${teachers.first['id']}' : null);

      if (mounted) {
        setState(() {
          _teachers = teachers;
          _selectedTeacherId = activeId;
          _loadingTeachers = false;
        });
      }
      if (activeId != null) {
        await _loadTeacherCalendar(activeId, forceRefresh: forceRefresh);
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiErrorParser.fromDioException(e).message;
          _loadingTeachers = false;
        });
      }
    }
  }

  Future<void> _ensureStudentsLoaded() async {
    if (_students.isNotEmpty) return;
    try {
      final res = await ref
          .read(dioProvider)
          .get<dynamic>(ApiEndpoints.students);
      final sBody = res.data;
      final rawStudents = sBody is List
          ? sBody
          : (sBody is Map<String, dynamic> ? sBody['students'] : null);
      final students = rawStudents is List
          ? rawStudents.whereType<Map<String, dynamic>>().toList(
              growable: false,
            )
          : const <Map<String, dynamic>>[];
      if (mounted) {
        setState(() => _students = students);
      }
    } catch (_) {
      // Non-fatal; sheet handles empty student list gracefully
    }
  }

  Future<void> _loadTeacherCalendar(
    String teacherId, {
    bool forceRefresh = false,
  }) async {
    final cached = _calendarCache[teacherId];
    if (!forceRefresh && cached != null) {
      setState(() {
        _slots = cached.slots;
        _lessons = cached.lessons;
        _loadingCalendar = false;
      });
      return;
    }

    setState(() => _loadingCalendar = true);
    try {
      final dio = ref.read(dioProvider);
      final res = await dio.get<Map<String, dynamic>>(
        ApiEndpoints.teacherCalendar(teacherId),
      );
      final data = res.data ?? const <String, dynamic>{};
      final rawSlots = data['slots'] ?? data['timeSlots'];
      final rawLessons = data['lessons'] ?? data['upcomingLessons'];

      // Fallback to embedded teacher timeSlots if calendar endpoint omits slots
      final fallbackTeacher = _teachers.firstWhere(
        (t) => '${t['id']}' == teacherId,
        orElse: () => const <String, dynamic>{},
      );
      final resolvedSlots = rawSlots is List
          ? rawSlots.whereType<Map<String, dynamic>>().toList(growable: false)
          : (fallbackTeacher['timeSlots'] is List
                ? (fallbackTeacher['timeSlots'] as List)
                      .whereType<Map<String, dynamic>>()
                      .toList(growable: false)
                : const <Map<String, dynamic>>[]);

      final resolvedLessons = rawLessons is List
          ? rawLessons.whereType<Map<String, dynamic>>().toList(growable: false)
          : const <Map<String, dynamic>>[];

      _calendarCache[teacherId] = (
        slots: resolvedSlots,
        lessons: resolvedLessons,
      );

      if (mounted) {
        setState(() {
          _slots = resolvedSlots;
          _lessons = resolvedLessons;
          _loadingCalendar = false;
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() => _loadingCalendar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiErrorParser.fromDioException(e).message)),
        );
      }
    }
  }

  Map<String, dynamic>? get _activeTeacher {
    if (_selectedTeacherId == null) return null;
    for (final t in _teachers) {
      if ('${t['id']}' == _selectedTeacherId) return t;
    }
    return null;
  }

  String _teacherName(Map<String, dynamic> t) {
    final u = t['user'] is Map<String, dynamic>
        ? t['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final n = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
    return n.isEmpty ? 'Teacher' : n;
  }

  String? _teacherAvatar(Map<String, dynamic> t) {
    final u = t['user'] is Map<String, dynamic>
        ? t['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return u['avatarUrl']?.toString();
  }

  DateTime _nextDateForDay(int dayOfWeek) {
    final now = IsraelTime.now();
    final cur = now.weekday % 7;
    var delta = dayOfWeek - cur;
    if (delta <= 0) delta += 7;
    return DateTime(now.year, now.month, now.day + delta);
  }

  void _openAddSlotSheet() {
    final teacherId = _selectedTeacherId;
    if (teacherId == null) return;
    final timeCtrl = TextEditingController(text: '10:00');
    int day = _selectedDay;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: const EdgeInsets.all(EngrewSpacing.md),
          padding: EdgeInsets.fromLTRB(
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          decoration: BoxDecoration(
            color: Theme.of(ctx).brightness == Brightness.dark
                ? const Color(0xFF061A22)
                : Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add Weekly Time Slot',
                style: Theme.of(ctx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: EngrewSpacing.md),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var d = 0; d < 7; d++)
                    ChoiceChip(
                      label: Text(_weekDays[d]),
                      selected: day == d,
                      onSelected: (_) => setModalState(() => day = d),
                    ),
                ],
              ),
              const SizedBox(height: EngrewSpacing.md),
              TextField(
                controller: timeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Start Time (24h HH:MM, Israel Time)',
                  hintText: 'e.g. 09:00 or 16:30',
                ),
              ),
              const SizedBox(height: EngrewSpacing.lg),
              EngrewButton(
                label: 'Open Slot',
                icon: Icons.add_rounded,
                variant: EngrewButtonVariant.accent,
                isLoading: saving,
                onPressed: () async {
                  final t = timeCtrl.text.trim();
                  if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(t)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Use 24h HH:MM format (e.g. 09:30).'),
                      ),
                    );
                    return;
                  }
                  setModalState(() => saving = true);
                  try {
                    await ref
                        .read(dioProvider)
                        .post<Map<String, dynamic>>(
                          ApiEndpoints.teacherSlots(teacherId),
                          data: {
                            'dayOfWeek': day,
                            'startTime': t,
                            'durationMinutes': 30,
                          },
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    setState(() => _selectedDay = day);
                    await _loadTeacherCalendar(teacherId, forceRefresh: true);
                  } on DioException catch (e) {
                    setModalState(() => saving = false);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ApiErrorParser.fromDioException(e).message,
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEditZoomSheet() {
    final teacher = _activeTeacher;
    if (teacher == null) return;
    final ctrl = TextEditingController(
      text: (teacher['zoomLink'] ?? '').toString(),
    );
    showEngrewGlassDialog<String>(
      context: context,
      title: 'Teacher Zoom Link',
      message:
          'Update default live classroom link for ${_teacherName(teacher)}.',
      icon: Icons.videocam_rounded,
      cancelLabel: 'Cancel',
      confirmLabel: 'Save Link',
      content: TextField(
        controller: ctrl,
        decoration: const InputDecoration(
          labelText: 'Zoom URL',
          hintText: 'https://zoom.us/j/...',
        ),
      ),
      onConfirm: (ctx) async {
        final link = ctrl.text.trim();
        Navigator.of(ctx).pop();
        if (link.isEmpty) return;
        try {
          await ref
              .read(dioProvider)
              .patch<Map<String, dynamic>>(
                ApiEndpoints.teacherZoomLink('${teacher['id']}'),
                data: {'zoomLink': link},
              );
          if (mounted) {
            setState(() {
              _teachers = _teachers
                  .map((t) {
                    if ('${t['id']}' == '${teacher['id']}') {
                      return {...t, 'zoomLink': link};
                    }
                    return t;
                  })
                  .toList(growable: false);
            });
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Zoom link updated!')));
          }
        } on DioException catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ApiErrorParser.fromDioException(e).message),
              ),
            );
          }
        }
      },
    );
  }

  Future<void> _openBookStudentSheet(Map<String, dynamic> slot) async {
    final teacherId = _selectedTeacherId;
    if (teacherId == null) return;
    await _ensureStudentsLoaded();
    if (!mounted) return;
    String? selectedStudentId = _students.isNotEmpty
        ? '${_students.first['id']}'
        : null;
    int duration = 25;
    bool recurring = false;
    int weeks = 4;
    bool booking = false;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: const EdgeInsets.all(EngrewSpacing.md),
          padding: EdgeInsets.fromLTRB(
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          decoration: BoxDecoration(
            color: Theme.of(ctx).brightness == Brightness.dark
                ? const Color(0xFF061A22)
                : Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Book Student · ${_weekDays[_selectedDay]} ${IsraelTime.formatSlot12h('${slot['startTime'] ?? '09:00'}')}',
                style: Theme.of(ctx).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: EngrewSpacing.md),
              if (_students.isEmpty)
                const Text('No students available to book.')
              else
                DropdownButtonFormField<String>(
                  initialValue: selectedStudentId,
                  decoration: const InputDecoration(
                    labelText: 'Select Student',
                  ),
                  items: [
                    for (final s in _students)
                      DropdownMenuItem(
                        value: '${s['id']}',
                        child: Text(
                          s['user'] is Map<String, dynamic>
                              ? '${(s['user'] as Map)['firstName'] ?? ''} ${(s['user'] as Map)['lastName'] ?? ''}'
                                    .trim()
                              : '${s['id']}',
                        ),
                      ),
                  ],
                  onChanged: (v) => setModalState(() => selectedStudentId = v),
                ),
              const SizedBox(height: EngrewSpacing.md),
              Wrap(
                spacing: 6,
                children: [
                  for (final m in const [25, 40, 55])
                    ChoiceChip(
                      label: Text('$m min'),
                      selected: duration == m,
                      onSelected: (_) => setModalState(() => duration = m),
                    ),
                ],
              ),
              const SizedBox(height: EngrewSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Weekly Recurring (4 weeks)'),
                value: recurring,
                onChanged: (v) => setModalState(() => recurring = v),
              ),
              const SizedBox(height: EngrewSpacing.md),
              EngrewButton(
                label: recurring ? 'Book Weekly Series' : 'Book Lesson',
                icon: Icons.event_available_rounded,
                variant: EngrewButtonVariant.accent,
                isLoading: booking,
                onPressed: selectedStudentId == null
                    ? null
                    : () async {
                        setModalState(() => booking = true);
                        try {
                          final dio = ref.read(dioProvider);
                          final startTime = '${slot['startTime'] ?? '09:00'}';
                          if (recurring) {
                            await dio.post<Map<String, dynamic>>(
                              ApiEndpoints.lessonsRegular,
                              data: {
                                'studentId': selectedStudentId,
                                'teacherId': teacherId,
                                'durationMinutes': duration,
                                'weeksCount': weeks,
                                'recurringSlots': [
                                  {
                                    'dayOfWeek': _selectedDay,
                                    'startTime': startTime,
                                  },
                                ],
                              },
                            );
                          } else {
                            final targetDate = _nextDateForDay(_selectedDay);
                            final utc = IsraelTime.slotToUtc(
                              year: targetDate.year,
                              month: targetDate.month,
                              day: targetDate.day,
                              startTime: startTime,
                            );
                            await dio.post<Map<String, dynamic>>(
                              ApiEndpoints.lessons,
                              data: {
                                'studentId': selectedStudentId,
                                'teacherId': teacherId,
                                'timeSlotId': '${slot['id']}',
                                'scheduledAt': utc.toUtc().toIso8601String(),
                                'durationMinutes': duration,
                                'lessonType': 'ONE_TIME',
                              },
                            );
                          }
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Lesson booked on calendar!'),
                              ),
                            );
                          }
                          await _loadTeacherCalendar(
                            teacherId,
                            forceRefresh: true,
                          );
                        } on DioException catch (e) {
                          setModalState(() => booking = false);
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ApiErrorParser.fromDioException(e).message,
                                ),
                              ),
                            );
                          }
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteSlot(String slotId) async {
    final teacherId = _selectedTeacherId;
    if (teacherId == null) return;
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Delete Time Slot?',
      message:
          'This removes the weekly open slot from the teacher\'s calendar.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: Icons.delete_outline_rounded,
      isDestructive: true,
    );
    if (ok != true) return;
    try {
      await ref
          .read(dioProvider)
          .delete<Map<String, dynamic>>(
            ApiEndpoints.teacherSlotById(teacherId, slotId),
          );
      await _loadTeacherCalendar(teacherId, forceRefresh: true);
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiErrorParser.fromDioException(e).message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final activeTeacher = _activeTeacher;

    final daySlots =
        _slots
            .where(
              (s) => ((s['dayOfWeek'] as num?)?.toInt() ?? -1) == _selectedDay,
            )
            .toList()
          ..sort(
            (a, b) =>
                '${a['startTime'] ?? ''}'.compareTo('${b['startTime'] ?? ''}'),
          );

    final dayLessons = _lessons.where((l) {
      final dt = DateTime.tryParse('${l['scheduledAt'] ?? ''}');
      if (dt == null) return false;
      final ist = IsraelTime.fromDateTime(dt);
      return (ist.weekday % 7) == _selectedDay && l['status'] != 'CANCELLED';
    }).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Teachers Calendar'),
        actions: [
          if (activeTeacher != null) ...[
            IconButton(
              tooltip: 'Edit Zoom Link',
              icon: const Icon(Icons.videocam_outlined),
              onPressed: _openEditZoomSheet,
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: EngrewColors.olive500,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _openAddSlotSheet,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Slot'),
              ),
            ),
          ],
        ],
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: _loadingTeachers
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : RefreshIndicator(
                    onRefresh: _loadInitial,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        EngrewSpacing.lg,
                        EngrewSpacing.xs,
                        EngrewSpacing.lg,
                        132,
                      ),
                      children: [
                        // 1. Horizontal Teacher Photo Selector
                        SizedBox(
                          height: 122,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _teachers.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, idx) {
                              final t = _teachers[idx];
                              final id = '${t['id']}';
                              final selected = id == _selectedTeacherId;
                              final slotCount = t['timeSlots'] is List
                                  ? (t['timeSlots'] as List).length
                                  : 0;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedTeacherId = id);
                                  _loadTeacherCalendar(id);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 112,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    color: selected
                                        ? EngrewColors.teal800
                                        : (theme.brightness == Brightness.dark
                                              ? Colors.white.withValues(
                                                  alpha: 0.08,
                                                )
                                              : Colors.white.withValues(
                                                  alpha: 0.88,
                                                )),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFFD4AF37)
                                          : EngrewColors.teal900.withValues(
                                              alpha: 0.12,
                                            ),
                                      width: selected ? 1.8 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      EngrewAdaptiveImage(
                                        src: _teacherAvatar(t),
                                        size: 46,
                                        apiOrigin: apiOrigin,
                                        fallbackName: _teacherName(t),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _teacherName(t),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: selected
                                                  ? Colors.white
                                                  : null,
                                            ),
                                      ),
                                      Text(
                                        '$slotCount slots',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontSize: 10.5,
                                              color: selected
                                                  ? const Color(0xFFF6DE96)
                                                  : EngrewColors.mutedText(
                                                      theme.brightness,
                                                    ),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.md),

                        // 2. Weekly Calendar Day Selector (Sun–Sat with live counts)
                        SizedBox(
                          height: 44,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: 7,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (_, day) {
                              final count = _slots
                                  .where(
                                    (s) =>
                                        ((s['dayOfWeek'] as num?)?.toInt() ??
                                            -1) ==
                                        day,
                                  )
                                  .length;
                              return ChoiceChip(
                                label: Text('${_weekDays[day]} ($count)'),
                                selected: _selectedDay == day,
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _selectedDay = day);
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.md),

                        if (_loadingCalendar)
                          const Padding(
                            padding: EdgeInsets.all(EngrewSpacing.xxl),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else ...[
                          // 3. Booked Lessons on this day
                          if (dayLessons.isNotEmpty) ...[
                            Text(
                              'Booked Lessons (${dayLessons.length})',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: EngrewSpacing.xs),
                            for (final l in dayLessons)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: EngrewSpacing.sm,
                                ),
                                child: LiquidGlassSurface(
                                  forceGlass: true,
                                  borderRadius: 20,
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          color: EngrewColors.liveLight
                                              .withValues(alpha: 0.16),
                                        ),
                                        child: const Icon(
                                          Icons.event_available_rounded,
                                          color: EngrewColors.liveLight,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l['student'] is Map &&
                                                      (l['student']
                                                              as Map)['user']
                                                          is Map
                                                  ? '${((l['student'] as Map)['user'] as Map)['firstName'] ?? ''} ${((l['student'] as Map)['user'] as Map)['lastName'] ?? ''}'
                                                        .trim()
                                                  : 'Booked Lesson',
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            Text(
                                              '${IsraelTime.format12h(DateTime.tryParse('${l['scheduledAt']}') ?? DateTime.now())} · ${l['durationMinutes'] ?? 25}m · ${l['status']}',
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
                                      if ('${l['zoomLink'] ?? ''}'.isNotEmpty)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.videocam_rounded,
                                            color: EngrewColors.teal500,
                                          ),
                                          onPressed: () {
                                            final uri = Uri.tryParse(
                                              '${l['zoomLink']}',
                                            );
                                            if (uri != null) {
                                              launchUrl(
                                                uri,
                                                mode: LaunchMode
                                                    .externalApplication,
                                              );
                                            }
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: EngrewSpacing.md),
                          ],

                          // 4. Weekly Time Slots on this day
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_weekDays[_selectedDay]} Slots (${daySlots.length})',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Israel Time (IST/IDT)',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: EngrewColors.mutedText(
                                    theme.brightness,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.sm),

                          if (daySlots.isEmpty)
                            LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 24,
                              padding: const EdgeInsets.all(EngrewSpacing.xxl),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 40,
                                    color: EngrewColors.teal400,
                                  ),
                                  const SizedBox(height: EngrewSpacing.sm),
                                  Text(
                                    'No slots on ${_weekDays[_selectedDay]}.',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: EngrewSpacing.md),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: EngrewColors.olive500,
                                      foregroundColor: Colors.white,
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: _openAddSlotSheet,
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Add Weekly Slot'),
                                  ),
                                ],
                              ),
                            )
                          else
                            for (final slot in daySlots)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: EngrewSpacing.sm,
                                ),
                                child: LiquidGlassSurface(
                                  forceGlass: true,
                                  borderRadius: 20,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: EngrewSpacing.md,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          color: EngrewColors.teal500
                                              .withValues(alpha: 0.14),
                                        ),
                                        child: Text(
                                          IsraelTime.formatSlot12h(
                                            '${slot['startTime'] ?? '09:00'}',
                                          ),
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    theme.brightness ==
                                                        Brightness.dark
                                                    ? EngrewColors.teal300
                                                    : EngrewColors.teal800,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: EngrewSpacing.md),
                                      Expanded(
                                        child: Text(
                                          slot['isBooked'] == true
                                              ? 'Booked'
                                              : 'Available',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: slot['isBooked'] == true
                                                    ? EngrewColors.liveLight
                                                    : EngrewColors.mutedText(
                                                        theme.brightness,
                                                      ),
                                              ),
                                        ),
                                      ),
                                      if (slot['isBooked'] != true)
                                        FilledButton.tonal(
                                          style: FilledButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          onPressed: () =>
                                              _openBookStudentSheet(slot),
                                          child: const Text('Book'),
                                        ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Color(0xFFEF4444),
                                          size: 20,
                                        ),
                                        onPressed: () =>
                                            _deleteSlot('${slot['id']}'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
