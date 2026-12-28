import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/teacher_workspace_repository.dart';

/// Liquid Glass Teacher Content Hub replacing `PhasePlaceholderScreen` on
/// `AppRoutes.teacherContent`.
///
/// 1:1 functional parity with web `TeacherDashboard.tsx` tabs:
/// 1. Homework Bank (Catalog), Assign Template / Custom Homework, & Review
/// 2. Custom Practice Games Builder & Management (Flashcard, Matching, Quiz)
/// 3. Recorded Sessions / Videos Management (Google Drive / YouTube)
class TeacherContentScreen extends ConsumerStatefulWidget {
  const TeacherContentScreen({super.key});

  @override
  ConsumerState<TeacherContentScreen> createState() =>
      _TeacherContentScreenState();
}

class _TeacherContentScreenState extends ConsumerState<TeacherContentScreen> {
  int _sectionIndex = 0; // 0: Homework, 1: Games, 2: Recordings

  // Homework filters
  bool _showHomeworkBank = true;
  String _hwSearch = '';
  String _hwLevelFilter = 'ALL';

  // Games filters
  String _gameLevelFilter = 'ALL';
  String _gameTypeFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.navContent),
        backgroundColor: Colors.transparent,
        actions: [
          if (_sectionIndex == 0)
            IconButton(
              tooltip: 'Assign Custom Homework',
              icon: const Icon(Icons.assignment_add),
              onPressed: () => _openCustomHomeworkSheet(context),
            )
          else if (_sectionIndex == 1)
            IconButton(
              tooltip: 'Create Custom Game',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => _openGameBuilderSheet(context),
            )
          else
            IconButton(
              tooltip: 'Add Recorded Session',
              icon: const Icon(Icons.video_call_rounded),
              onPressed: () => _openAddRecordingSheet(context),
            ),
        ],
      ),
      body: EngrewAmbientBackdrop(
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
                child: LiquidGlassSurface(
                  padding: const EdgeInsets.all(6),
                  borderRadius: EngrewRadii.pill,
                  child: Row(
                    children: [
                      _HubSegment(
                        icon: Icons.menu_book_rounded,
                        label: 'Homework',
                        selected: _sectionIndex == 0,
                        onTap: () => setState(() => _sectionIndex = 0),
                      ),
                      _HubSegment(
                        icon: Icons.sports_esports_rounded,
                        label: 'Games',
                        selected: _sectionIndex == 1,
                        onTap: () => setState(() => _sectionIndex = 1),
                      ),
                      _HubSegment(
                        icon: Icons.play_circle_rounded,
                        label: 'Recordings',
                        selected: _sectionIndex == 2,
                        onTap: () => setState(() => _sectionIndex = 2),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: switch (_sectionIndex) {
                  0 => _buildHomeworkSection(context, theme),
                  1 => _buildGamesSection(context, theme),
                  _ => _buildRecordingsSection(context, theme),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 1. HOMEWORK SECTION ─────────────────────────────────────────────────────

  Widget _buildHomeworkSection(BuildContext context, ThemeData theme) {
    final catalogAsync = ref.watch(teacherHomeworkCatalogProvider);
    final submissionsAsync = ref.watch(teacherHomeworkListProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(teacherHomeworkCatalogProvider);
        ref.invalidate(teacherHomeworkListProvider);
        await Future.wait([
          ref.read(teacherHomeworkCatalogProvider.future),
          ref.read(teacherHomeworkListProvider.future),
        ]);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          EngrewSpacing.lg,
          EngrewSpacing.xs,
          EngrewSpacing.lg,
          120,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('Homework Bank'),
                      icon: Icon(Icons.library_books_rounded, size: 16),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('Submissions'),
                      icon: Icon(Icons.fact_check_rounded, size: 16),
                    ),
                  ],
                  selected: {_showHomeworkBank},
                  onSelectionChanged: (s) =>
                      setState(() => _showHomeworkBank = s.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: EngrewSpacing.md),
          if (_showHomeworkBank) ...[
            TextField(
              onChanged: (v) => setState(() => _hwSearch = v),
              decoration: InputDecoration(
                hintText: 'Search templates by title...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: theme.brightness == Brightness.dark
                    ? EngrewColors.slate900.withValues(alpha: 0.7)
                    : Colors.white.withValues(alpha: 0.85),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(EngrewRadii.lg),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['ALL', 'A1', 'A2', 'B1', 'B2', 'C1'].map((lvl) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(lvl),
                      selected: _hwLevelFilter == lvl,
                      onSelected: (_) => setState(() => _hwLevelFilter = lvl),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: EngrewSpacing.md),
            catalogAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => LiquidGlassSurface(
                child: Text(err.toString(), style: theme.textTheme.bodyMedium),
              ),
              data: (templates) {
                final filtered = templates.where((t) {
                  if (_hwLevelFilter != 'ALL' &&
                      t.levelCode.toUpperCase() != _hwLevelFilter) {
                    return false;
                  }
                  if (_hwSearch.trim().isNotEmpty) {
                    final q = _hwSearch.trim().toLowerCase();
                    final hay =
                        '${t.title} ${t.titleHe ?? ''} ${t.description ?? ''}'
                            .toLowerCase();
                    if (!hay.contains(q)) return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return LiquidGlassSurface(
                    child: Column(
                      children: [
                        const Icon(Icons.menu_book_outlined, size: 40),
                        const SizedBox(height: EngrewSpacing.sm),
                        Text(
                          'No homework templates match your filters.',
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.assignment_add),
                          label: const Text('Assign Custom Homework'),
                          onPressed: () => _openCustomHomeworkSheet(context),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: filtered.map((tpl) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                      child: LiquidGlassSurface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _StatusBadge(
                                  label: tpl.levelCode,
                                  color: EngrewColors.teal500,
                                ),
                                const SizedBox(width: 6),
                                _StatusBadge(
                                  label: '${tpl.questionCount} Qs',
                                  color: EngrewColors.olive500,
                                ),
                                const SizedBox(width: 6),
                                _StatusBadge(
                                  label: 'Pass ${tpl.passingPercentage}%',
                                  color: EngrewColors.slate400,
                                ),
                              ],
                            ),
                            const SizedBox(height: EngrewSpacing.sm),
                            Text(tpl.title, style: theme.textTheme.titleMedium),
                            if (tpl.description != null &&
                                tpl.description!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                tpl.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: EngrewSpacing.md),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: FilledButton.icon(
                                icon: const Icon(Icons.send_rounded, size: 16),
                                label: const Text('Assign to Student'),
                                onPressed: () =>
                                    _openAssignTemplateSheet(context, tpl),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ] else ...[
            submissionsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => LiquidGlassSurface(
                child: Text(err.toString(), style: theme.textTheme.bodyMedium),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return LiquidGlassSurface(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.assignment_turned_in_outlined,
                          size: 40,
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        Text(
                          'No assigned homework yet.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: items.map((hw) {
                    final statusColor = switch (hw.status) {
                      'REVIEWED' => EngrewColors.liveLight,
                      'SUBMITTED' => EngrewColors.warningLight,
                      _ => EngrewColors.teal500,
                    };
                    return Padding(
                      padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                      child: LiquidGlassSurface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    hw.title,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                _StatusBadge(
                                  label: hw.status,
                                  color: statusColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Student: ${hw.studentName}'
                              '${hw.dueDate != null ? ' · Due ${IsraelTime.formatDateShort(hw.dueDate!)}' : ''}'
                              '${hw.scorePercentage != null ? ' · Score ${hw.scorePercentage!.round()}%' : ''}',
                              style: theme.textTheme.bodySmall,
                            ),
                            if (hw.studentNote != null &&
                                hw.studentNote!.isNotEmpty) ...[
                              const SizedBox(height: EngrewSpacing.sm),
                              Text(
                                'Student Note: ${hw.studentNote!}',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                            if (hw.teacherFeedback != null &&
                                hw.teacherFeedback!.isNotEmpty) ...[
                              const SizedBox(height: EngrewSpacing.xs),
                              Text(
                                'Your Feedback: ${hw.teacherFeedback!}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: EngrewColors.liveLight,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: EngrewSpacing.sm),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (hw.attachmentUrl != null &&
                                    hw.attachmentUrl!.isNotEmpty)
                                  OutlinedButton.icon(
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Attachment'),
                                    onPressed: () =>
                                        _launchExternalUrl(hw.attachmentUrl!),
                                  ),
                                FilledButton.tonalIcon(
                                  icon: const Icon(
                                    Icons.rate_review_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    hw.status == 'REVIEWED'
                                        ? 'Update Feedback'
                                        : 'Review & Feedback',
                                  ),
                                  onPressed: () =>
                                      _openReviewHomeworkSheet(context, hw),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  // ── 2. GAMES SECTION ────────────────────────────────────────────────────────

  Widget _buildGamesSection(BuildContext context, ThemeData theme) {
    final gamesAsync = ref.watch(teacherGamesProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(teacherGamesProvider);
        await ref.read(teacherGamesProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          EngrewSpacing.lg,
          EngrewSpacing.xs,
          EngrewSpacing.lg,
          120,
        ),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['ALL', 'FLASHCARD', 'MATCHING', 'QUIZ'].map((type) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: _gameTypeFilter == type,
                    onSelected: (_) => setState(() => _gameTypeFilter = type),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: EngrewSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  [
                    'ALL',
                    'BEGINNER',
                    'ELEMENTARY',
                    'INTERMEDIATE',
                    'UPPER_INTERMEDIATE',
                    'ADVANCED',
                    'FLUENT',
                  ].map((lvl) {
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(lvl),
                        selected: _gameLevelFilter == lvl,
                        onSelected: (_) =>
                            setState(() => _gameLevelFilter = lvl),
                      ),
                    );
                  }).toList(),
            ),
          ),
          const SizedBox(height: EngrewSpacing.md),
          gamesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => LiquidGlassSurface(child: Text(err.toString())),
            data: (games) {
              final filtered = games.where((g) {
                if (_gameTypeFilter != 'ALL' && g.gameType != _gameTypeFilter) {
                  return false;
                }
                if (_gameLevelFilter != 'ALL' && g.level != _gameLevelFilter) {
                  return false;
                }
                return true;
              }).toList();

              if (filtered.isEmpty) {
                return LiquidGlassSurface(
                  child: Column(
                    children: [
                      const Icon(Icons.sports_esports_outlined, size: 40),
                      const SizedBox(height: EngrewSpacing.sm),
                      Text(
                        'No practice games found.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: EngrewSpacing.sm),
                      FilledButton.icon(
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Create Custom Game'),
                        onPressed: () => _openGameBuilderSheet(context),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: filtered.map((game) {
                  final itemCount = switch (game.gameType) {
                    'FLASHCARD' =>
                      (game.configJson['cards'] as List?)?.length ?? 0,
                    'MATCHING' =>
                      (game.configJson['pairs'] as List?)?.length ?? 0,
                    'QUIZ' =>
                      (game.configJson['questions'] as List?)?.length ?? 0,
                    _ => 0,
                  };
                  return Padding(
                    padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                    child: LiquidGlassSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _StatusBadge(
                                label: game.gameType,
                                color: EngrewColors.teal500,
                              ),
                              const SizedBox(width: 6),
                              _StatusBadge(
                                label: game.level,
                                color: EngrewColors.olive500,
                              ),
                              const Spacer(),
                              Text(
                                '+${game.pointsReward} XP',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: EngrewColors.goldText(
                                    theme.brightness,
                                  ),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          Text(game.title, style: theme.textTheme.titleMedium),
                          if (game.titleHe.isNotEmpty)
                            Text(
                              game.titleHe,
                              textDirection: TextDirection.rtl,
                              style: theme.textTheme.bodySmall,
                            ),
                          const SizedBox(height: 4),
                          Text(
                            '$itemCount items configured',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.edit_rounded, size: 16),
                                label: const Text('Edit'),
                                onPressed: () =>
                                    _openGameBuilderSheet(context, game: game),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Delete Game',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: EngrewColors.dangerLight,
                                ),
                                onPressed: () => _confirmDeleteGame(game),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── 3. RECORDINGS SECTION ───────────────────────────────────────────────────

  Widget _buildRecordingsSection(BuildContext context, ThemeData theme) {
    final recordingsAsync = ref.watch(teacherRecordedSessionsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(teacherRecordedSessionsProvider);
        await ref.read(teacherRecordedSessionsProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          EngrewSpacing.lg,
          EngrewSpacing.xs,
          EngrewSpacing.lg,
          120,
        ),
        children: [
          recordingsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => LiquidGlassSurface(child: Text(err.toString())),
            data: (sessions) {
              if (sessions.isEmpty) {
                return LiquidGlassSurface(
                  child: Column(
                    children: [
                      const Icon(Icons.video_library_outlined, size: 40),
                      const SizedBox(height: EngrewSpacing.sm),
                      Text(
                        'No recorded sessions added yet.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: EngrewSpacing.sm),
                      FilledButton.icon(
                        icon: const Icon(Icons.video_call_rounded),
                        label: const Text('Add Recorded Session'),
                        onPressed: () => _openAddRecordingSheet(context),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: sessions.map((rec) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                    child: LiquidGlassSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _StatusBadge(
                                label: 'Session #${rec.sessionNumber}',
                                color: EngrewColors.teal500,
                              ),
                              const SizedBox(width: 6),
                              _StatusBadge(
                                label: '${rec.durationMinutes}m',
                                color: EngrewColors.olive500,
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Delete Recording',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: EngrewColors.dangerLight,
                                ),
                                onPressed: () => _confirmDeleteRecording(rec),
                              ),
                            ],
                          ),
                          Text(rec.title, style: theme.textTheme.titleMedium),
                          if (rec.titleHe != null && rec.titleHe!.isNotEmpty)
                            Text(
                              rec.titleHe!,
                              textDirection: TextDirection.rtl,
                              style: theme.textTheme.bodySmall,
                            ),
                          const SizedBox(height: 4),
                          Text(
                            '${rec.category} · ${rec.studentName ?? 'All Students'}',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (rec.description != null &&
                              rec.description!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              rec.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: EngrewSpacing.sm),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: FilledButton.tonalIcon(
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: const Text('Open Video'),
                              onPressed: () => _launchExternalUrl(rec.videoUrl),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── MODAL SHEETS & ACTIONS ──────────────────────────────────────────────────

  Future<void> _launchExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !(await canLaunchUrl(uri))) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Cannot open URL.')));
      }
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openAssignTemplateSheet(
    BuildContext context,
    HomeworkTemplateItem template,
  ) async {
    String? selectedStudentId;
    final notesCtrl = TextEditingController();
    final dueCtrl = TextEditingController();
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final studentsAsync = sheetRef.watch(
            teacherAssignableStudentsProvider,
          );
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    0,
                    EngrewSpacing.lg,
                    MediaQuery.of(ctx).viewInsets.bottom + EngrewSpacing.xl,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Assign Template',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${template.title} (${template.levelCode})',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        studentsAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text(e.toString()),
                          data: (students) {
                            return DropdownButtonFormField<String>(
                              initialValue: selectedStudentId,
                              decoration: const InputDecoration(
                                labelText: 'Select Student',
                              ),
                              items: students
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s.id,
                                      child: Text('${s.name} (${s.levelCode})'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setSheetState(() => selectedStudentId = v),
                            );
                          },
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: dueCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Due Date (YYYY-MM-DD, optional)',
                            hintText: '2026-12-31',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: notesCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Custom Teacher Notes (optional)',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),
                        FilledButton.icon(
                          icon: const Icon(Icons.send_rounded),
                          label: Text(
                            submitting ? 'Assigning...' : 'Assign Homework',
                          ),
                          onPressed: submitting || selectedStudentId == null
                              ? null
                              : () async {
                                  setSheetState(() => submitting = true);
                                  try {
                                    await ref
                                        .read(
                                          teacherWorkspaceRepositoryProvider,
                                        )
                                        .assignHomeworkTemplate(
                                          templateId: template.id,
                                          studentId: selectedStudentId!,
                                          dueDateIso: dueCtrl.text.trim(),
                                          customNotes: notesCtrl.text.trim(),
                                        );
                                    ref.invalidate(teacherHomeworkListProvider);
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Homework template assigned!',
                                              ),
                                            ),
                                          );
                                    }
                                  } on AppFailure catch (e) {
                                    setSheetState(() => submitting = false);
                                    if (ctx.mounted) {
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        SnackBar(content: Text(e.message)),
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
            },
          );
        },
      ),
    );
    notesCtrl.dispose();
    dueCtrl.dispose();
  }

  Future<void> _openCustomHomeworkSheet(BuildContext context) async {
    final auth = ref.read(authControllerProvider);
    final teacherId = auth is AuthAuthenticated
        ? (auth.user.teacherProfileId ?? auth.user.id)
        : '';
    String? selectedStudentId;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final attachCtrl = TextEditingController();
    final dueCtrl = TextEditingController();
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final studentsAsync = sheetRef.watch(
            teacherAssignableStudentsProvider,
          );
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    0,
                    EngrewSpacing.lg,
                    MediaQuery.of(ctx).viewInsets.bottom + EngrewSpacing.xl,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Assign Custom Homework',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        studentsAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text(e.toString()),
                          data: (students) => DropdownButtonFormField<String>(
                            initialValue: selectedStudentId,
                            decoration: const InputDecoration(
                              labelText: 'Select Student',
                            ),
                            items: students
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s.id,
                                    child: Text('${s.name} (${s.levelCode})'),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setSheetState(() => selectedStudentId = v),
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: titleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Homework Title *',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: descCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Instructions / Description',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: attachCtrl,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'PDF / Google Drive Link (optional)',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: dueCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Due Date (YYYY-MM-DD, optional)',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),
                        FilledButton.icon(
                          icon: const Icon(Icons.assignment_turned_in_rounded),
                          label: Text(
                            submitting ? 'Saving...' : 'Assign Homework',
                          ),
                          onPressed: submitting || selectedStudentId == null
                              ? null
                              : () async {
                                  if (titleCtrl.text.trim().isEmpty) return;
                                  setSheetState(() => submitting = true);
                                  try {
                                    await ref
                                        .read(
                                          teacherWorkspaceRepositoryProvider,
                                        )
                                        .createCustomHomework(
                                          studentId: selectedStudentId!,
                                          teacherId: teacherId,
                                          title: titleCtrl.text.trim(),
                                          description: descCtrl.text.trim(),
                                          attachmentUrl: attachCtrl.text.trim(),
                                          dueDateIso: dueCtrl.text.trim(),
                                        );
                                    ref.invalidate(teacherHomeworkListProvider);
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                      setState(() => _showHomeworkBank = false);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Custom homework assigned!',
                                              ),
                                            ),
                                          );
                                    }
                                  } on AppFailure catch (e) {
                                    setSheetState(() => submitting = false);
                                    if (ctx.mounted) {
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        SnackBar(content: Text(e.message)),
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
            },
          );
        },
      ),
    );
    titleCtrl.dispose();
    descCtrl.dispose();
    attachCtrl.dispose();
    dueCtrl.dispose();
  }

  Future<void> _openReviewHomeworkSheet(
    BuildContext context,
    TeacherHomeworkItem hw,
  ) async {
    final feedbackCtrl = TextEditingController(text: hw.teacherFeedback ?? '');
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              0,
              EngrewSpacing.lg,
              MediaQuery.of(ctx).viewInsets.bottom + EngrewSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Review Homework',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${hw.title} · ${hw.studentName}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: EngrewSpacing.md),
                TextField(
                  controller: feedbackCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Teacher Feedback *',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: EngrewSpacing.lg),
                FilledButton.icon(
                  icon: const Icon(Icons.check_circle_rounded),
                  label: Text(submitting ? 'Sending...' : 'Send Feedback'),
                  onPressed: submitting
                      ? null
                      : () async {
                          if (feedbackCtrl.text.trim().isEmpty) return;
                          setSheetState(() => submitting = true);
                          try {
                            await ref
                                .read(teacherWorkspaceRepositoryProvider)
                                .reviewHomework(
                                  homeworkId: hw.id,
                                  teacherFeedback: feedbackCtrl.text.trim(),
                                );
                            ref.invalidate(teacherHomeworkListProvider);
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Homework feedback sent!'),
                                ),
                              );
                            }
                          } on AppFailure catch (e) {
                            setSheetState(() => submitting = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    feedbackCtrl.dispose();
  }

  Future<void> _openGameBuilderSheet(
    BuildContext context, {
    TeacherGameItem? game,
  }) async {
    final titleCtrl = TextEditingController(
      text: game?.title ?? 'Everyday Greetings',
    );
    final titleHeCtrl = TextEditingController(
      text: game?.titleHe ?? 'ברכות יומיומיות',
    );
    final descCtrl = TextEditingController(text: game?.description ?? '');
    final pointsCtrl = TextEditingController(
      text: '${game?.pointsReward ?? 20}',
    );
    const validGameTypes = ['FLASHCARD', 'MATCHING', 'QUIZ'];
    const validLevels = [
      'BEGINNER',
      'ELEMENTARY',
      'INTERMEDIATE',
      'UPPER_INTERMEDIATE',
      'ADVANCED',
      'FLUENT',
    ];
    String gameType = validGameTypes.contains(game?.gameType)
        ? game!.gameType
        : 'FLASHCARD';
    String level = validLevels.contains(game?.level) ? game!.level : 'BEGINNER';

    final List<Map<String, String>> cards = [];
    final List<Map<String, String>> pairs = [];
    final List<Map<String, dynamic>> questions = [];

    if (game != null) {
      if (game.gameType == 'FLASHCARD' && game.configJson['cards'] is List) {
        for (final c
            in (game.configJson['cards'] as List)
                .whereType<Map<String, dynamic>>()) {
          cards.add({
            'front': (c['front'] ?? '').toString(),
            'back': (c['back'] ?? '').toString(),
            'example': (c['example'] ?? '').toString(),
          });
        }
      } else if (game.gameType == 'MATCHING' &&
          game.configJson['pairs'] is List) {
        for (final p
            in (game.configJson['pairs'] as List)
                .whereType<Map<String, dynamic>>()) {
          pairs.add({
            'hebrew': (p['hebrew'] ?? '').toString(),
            'english': (p['english'] ?? '').toString(),
          });
        }
      } else if (game.gameType == 'QUIZ' &&
          game.configJson['questions'] is List) {
        for (final q
            in (game.configJson['questions'] as List)
                .whereType<Map<String, dynamic>>()) {
          final opts = (q['options'] is List)
              ? (q['options'] as List).map((e) => e.toString()).toList()
              : <String>['', '', '', ''];
          while (opts.length < 4) {
            opts.add('');
          }
          questions.add({
            'question': (q['question'] ?? '').toString(),
            'questionHe': (q['questionHe'] ?? '').toString(),
            'options': opts,
            'correctIndex': ((q['correctIndex'] as num?)?.toInt() ?? 0).clamp(
              0,
              3,
            ),
          });
        }
      }
    }

    if (cards.isEmpty) {
      cards.addAll([
        {
          'front': 'שָׁלוֹם',
          'back': 'Hello / Peace',
          'example': 'שלום, מה נשמע?',
        },
        {'front': 'תּוֹדָה', 'back': 'Thank you', 'example': 'תודה רבה'},
      ]);
    }
    if (pairs.isEmpty) {
      pairs.addAll([
        {'hebrew': 'אֶחָד (Echad)', 'english': 'One'},
        {'hebrew': 'שְׁנַיִם (Shnayim)', 'english': 'Two'},
      ]);
    }
    if (questions.isEmpty) {
      questions.add({
        'question': 'Which word means "Water" in Hebrew?',
        'questionHe': 'איזו מילה פירושה מים?',
        'options': ['לחם', 'מים', 'בית', 'ספר'],
        'correctIndex': 1,
      });
    }

    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.85,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  0,
                  EngrewSpacing.lg,
                  MediaQuery.of(ctx).viewInsets.bottom + EngrewSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      game == null ? 'Create Practice Game' : 'Edit Game',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    Expanded(
                      child: ListView(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: gameType,
                                  decoration: const InputDecoration(
                                    labelText: 'Game Type',
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'FLASHCARD',
                                      child: Text('Flashcards'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'MATCHING',
                                      child: Text('Matching'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'QUIZ',
                                      child: Text('Quiz'),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setSheetState(() => gameType = v);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: level,
                                  decoration: const InputDecoration(
                                    labelText: 'Level',
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'BEGINNER',
                                      child: Text('Beginner'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'ELEMENTARY',
                                      child: Text('Elementary'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'INTERMEDIATE',
                                      child: Text('Intermediate'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'UPPER_INTERMEDIATE',
                                      child: Text('Upper Intermediate'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'ADVANCED',
                                      child: Text('Advanced'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'FLUENT',
                                      child: Text('Fluent'),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setSheetState(() => level = v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          TextField(
                            controller: titleCtrl,
                            decoration: const InputDecoration(
                              labelText: 'English Title *',
                            ),
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          TextField(
                            controller: titleHeCtrl,
                            textDirection: TextDirection.rtl,
                            decoration: const InputDecoration(
                              labelText: 'Hebrew Title *',
                            ),
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: descCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Description',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: pointsCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'XP Points',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          if (gameType == 'FLASHCARD') ...[
                            Text(
                              'Flashcards (${cards.length})',
                              style: Theme.of(ctx).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            ...cards.asMap().entries.map((e) {
                              final idx = e.key;
                              final c = e.value;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Text('Card #${idx + 1}'),
                                          const Spacer(),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                            ),
                                            onPressed: cards.length > 1
                                                ? () => setSheetState(
                                                    () => cards.removeAt(idx),
                                                  )
                                                : null,
                                          ),
                                        ],
                                      ),
                                      TextFormField(
                                        initialValue: c['front'],
                                        textDirection: TextDirection.rtl,
                                        decoration: const InputDecoration(
                                          labelText: 'Front (Hebrew)',
                                        ),
                                        onChanged: (v) => c['front'] = v,
                                      ),
                                      TextFormField(
                                        initialValue: c['back'],
                                        decoration: const InputDecoration(
                                          labelText: 'Back (English)',
                                        ),
                                        onChanged: (v) => c['back'] = v,
                                      ),
                                      TextFormField(
                                        initialValue: c['example'],
                                        decoration: const InputDecoration(
                                          labelText: 'Example (optional)',
                                        ),
                                        onChanged: (v) => c['example'] = v,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add Flashcard'),
                              onPressed: () => setSheetState(
                                () => cards.add({
                                  'front': '',
                                  'back': '',
                                  'example': '',
                                }),
                              ),
                            ),
                          ] else if (gameType == 'MATCHING') ...[
                            Text(
                              'Matching Pairs (${pairs.length})',
                              style: Theme.of(ctx).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            ...pairs.asMap().entries.map((e) {
                              final idx = e.key;
                              final p = e.value;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Text('Pair #${idx + 1}'),
                                          const Spacer(),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                            ),
                                            onPressed: pairs.length > 2
                                                ? () => setSheetState(
                                                    () => pairs.removeAt(idx),
                                                  )
                                                : null,
                                          ),
                                        ],
                                      ),
                                      TextFormField(
                                        initialValue: p['hebrew'],
                                        decoration: const InputDecoration(
                                          labelText: 'Hebrew',
                                        ),
                                        onChanged: (v) => p['hebrew'] = v,
                                      ),
                                      TextFormField(
                                        initialValue: p['english'],
                                        decoration: const InputDecoration(
                                          labelText: 'English',
                                        ),
                                        onChanged: (v) => p['english'] = v,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add Pair'),
                              onPressed: () => setSheetState(
                                () => pairs.add({'hebrew': '', 'english': ''}),
                              ),
                            ),
                          ] else ...[
                            Text(
                              'Quiz Questions (${questions.length})',
                              style: Theme.of(ctx).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            ...questions.asMap().entries.map((e) {
                              final idx = e.key;
                              final q = e.value;
                              final opts = q['options'] as List<String>;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Text('Question #${idx + 1}'),
                                          const Spacer(),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                            ),
                                            onPressed: questions.length > 1
                                                ? () => setSheetState(
                                                    () =>
                                                        questions.removeAt(idx),
                                                  )
                                                : null,
                                          ),
                                        ],
                                      ),
                                      TextFormField(
                                        initialValue: q['question'] as String,
                                        decoration: const InputDecoration(
                                          labelText: 'Question (EN)',
                                        ),
                                        onChanged: (v) => q['question'] = v,
                                      ),
                                      TextFormField(
                                        initialValue: q['questionHe'] as String,
                                        textDirection: TextDirection.rtl,
                                        decoration: const InputDecoration(
                                          labelText: 'Question (HE)',
                                        ),
                                        onChanged: (v) => q['questionHe'] = v,
                                      ),
                                      for (var oi = 0; oi < 4; oi++)
                                        TextFormField(
                                          initialValue: opts[oi],
                                          decoration: InputDecoration(
                                            labelText: 'Option ${oi + 1}',
                                          ),
                                          onChanged: (v) => opts[oi] = v,
                                        ),
                                      DropdownButtonFormField<int>(
                                        initialValue: q['correctIndex'] as int,
                                        decoration: const InputDecoration(
                                          labelText: 'Correct Option',
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value: 0,
                                            child: Text('Option 1'),
                                          ),
                                          DropdownMenuItem(
                                            value: 1,
                                            child: Text('Option 2'),
                                          ),
                                          DropdownMenuItem(
                                            value: 2,
                                            child: Text('Option 3'),
                                          ),
                                          DropdownMenuItem(
                                            value: 3,
                                            child: Text('Option 4'),
                                          ),
                                        ],
                                        onChanged: (v) {
                                          if (v != null) {
                                            setSheetState(
                                              () => q['correctIndex'] = v,
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add Question'),
                              onPressed: () => setSheetState(
                                () => questions.add({
                                  'question': '',
                                  'questionHe': '',
                                  'options': ['', '', '', ''],
                                  'correctIndex': 0,
                                }),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.sm),
                    FilledButton.icon(
                      icon: const Icon(Icons.save_rounded),
                      label: Text(submitting ? 'Saving...' : 'Save Game'),
                      onPressed: submitting
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().isEmpty ||
                                  titleHeCtrl.text.trim().isEmpty) {
                                return;
                              }
                              setSheetState(() => submitting = true);
                              final configJson = switch (gameType) {
                                'FLASHCARD' => {'cards': cards},
                                'MATCHING' => {'pairs': pairs},
                                _ => {'questions': questions},
                              };
                              final payload = {
                                'title': titleCtrl.text.trim(),
                                'titleHe': titleHeCtrl.text.trim(),
                                if (descCtrl.text.trim().isNotEmpty)
                                  'description': descCtrl.text.trim(),
                                'gameType': gameType,
                                'level': level,
                                'configJson': configJson,
                                'pointsReward':
                                    int.tryParse(pointsCtrl.text.trim()) ?? 20,
                              };
                              try {
                                final repo = ref.read(
                                  teacherWorkspaceRepositoryProvider,
                                );
                                if (game == null) {
                                  await repo.createGame(payload);
                                } else {
                                  await repo.updateGame(game.id, payload);
                                }
                                ref.invalidate(teacherGamesProvider);
                                if (ctx.mounted) {
                                  Navigator.of(ctx).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Practice game saved!'),
                                    ),
                                  );
                                }
                              } on AppFailure catch (e) {
                                setSheetState(() => submitting = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(e.message)),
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
        },
      ),
    );
    titleCtrl.dispose();
    titleHeCtrl.dispose();
    descCtrl.dispose();
    pointsCtrl.dispose();
  }

  Future<void> _confirmDeleteGame(TeacherGameItem game) async {
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Delete Practice Game?',
      message: 'Remove "${game.title}" from the practice library?',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: Icons.delete_outline_rounded,
      isDestructive: true,
    );
    if (ok != true) return;
    try {
      await ref.read(teacherWorkspaceRepositoryProvider).deleteGame(game.id);
      ref.invalidate(teacherGamesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Game deleted.')));
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _openAddRecordingSheet(BuildContext context) async {
    String? selectedStudentId;
    final titleCtrl = TextEditingController();
    final titleHeCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'Grammar / דקדוק');
    final sessionNumCtrl = TextEditingController(text: '1');
    final durationCtrl = TextEditingController(text: '25');
    final videoUrlCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final studentsAsync = sheetRef.watch(teacherStudentsProvider);
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    0,
                    EngrewSpacing.lg,
                    MediaQuery.of(ctx).viewInsets.bottom + EngrewSpacing.xl,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Add Recorded Session',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        studentsAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const SizedBox.shrink(),
                          data: (students) => DropdownButtonFormField<String?>(
                            initialValue: selectedStudentId,
                            decoration: const InputDecoration(
                              labelText: 'Target Student (optional)',
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('All Students (Shared)'),
                              ),
                              ...students.map(
                                (s) => DropdownMenuItem<String?>(
                                  value: s.id,
                                  child: Text(s.name),
                                ),
                              ),
                            ],
                            onChanged: (v) =>
                                setSheetState(() => selectedStudentId = v),
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: titleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Session Title (EN) *',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: titleHeCtrl,
                          textDirection: TextDirection.rtl,
                          decoration: const InputDecoration(
                            labelText: 'Session Title (HE, optional)',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: categoryCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Category *',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: sessionNumCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Session #',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: durationCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Duration (min)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: videoUrlCtrl,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Video URL (Google Drive / YouTube) *',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        TextField(
                          controller: descCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Description (optional)',
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),
                        FilledButton.icon(
                          icon: const Icon(Icons.video_call_rounded),
                          label: Text(
                            submitting ? 'Saving...' : 'Publish Recording',
                          ),
                          onPressed: submitting
                              ? null
                              : () async {
                                  if (titleCtrl.text.trim().isEmpty ||
                                      videoUrlCtrl.text.trim().isEmpty) {
                                    return;
                                  }
                                  setSheetState(() => submitting = true);
                                  try {
                                    await ref
                                        .read(
                                          teacherWorkspaceRepositoryProvider,
                                        )
                                        .createRecordedSession(
                                          title: titleCtrl.text.trim(),
                                          titleHe: titleHeCtrl.text.trim(),
                                          category:
                                              categoryCtrl.text.trim().isEmpty
                                              ? 'General'
                                              : categoryCtrl.text.trim(),
                                          videoUrl: videoUrlCtrl.text.trim(),
                                          description: descCtrl.text.trim(),
                                          studentId: selectedStudentId,
                                          sessionNumber:
                                              int.tryParse(
                                                sessionNumCtrl.text.trim(),
                                              ) ??
                                              1,
                                          durationMinutes:
                                              int.tryParse(
                                                durationCtrl.text.trim(),
                                              ) ??
                                              25,
                                        );
                                    ref.invalidate(
                                      teacherRecordedSessionsProvider,
                                    );
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Recorded session added!',
                                              ),
                                            ),
                                          );
                                    }
                                  } on AppFailure catch (e) {
                                    setSheetState(() => submitting = false);
                                    if (ctx.mounted) {
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        SnackBar(content: Text(e.message)),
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
            },
          );
        },
      ),
    );
    titleCtrl.dispose();
    titleHeCtrl.dispose();
    categoryCtrl.dispose();
    sessionNumCtrl.dispose();
    durationCtrl.dispose();
    videoUrlCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _confirmDeleteRecording(TeacherRecordedSessionItem rec) async {
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: 'Remove Recorded Session?',
      message: 'Delete "${rec.title}" from the recorded sessions library?',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: Icons.delete_outline_rounded,
      isDestructive: true,
    );
    if (ok != true) return;
    try {
      await ref
          .read(teacherWorkspaceRepositoryProvider)
          .deleteRecordedSession(rec.id);
      ref.invalidate(teacherRecordedSessionsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recorded session removed.')),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}

class _HubSegment extends StatelessWidget {
  const _HubSegment({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? EngrewColors.teal600 : EngrewColors.teal800)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(EngrewRadii.pill),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white70 : EngrewColors.slate600),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? Colors.white
                        : (isDark ? Colors.white70 : EngrewColors.slate600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(EngrewRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
