import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/student_extras_repository.dart';
import '../providers/student_core_providers.dart';

/// Level Exams Screen (`GET /level-exams/my-exams`, `POST /level-exams/:id/submit`).
class StudentLevelExamsScreen extends ConsumerStatefulWidget {
  const StudentLevelExamsScreen({super.key});

  @override
  ConsumerState<StudentLevelExamsScreen> createState() =>
      _StudentLevelExamsScreenState();
}

class _StudentLevelExamsScreenState
    extends ConsumerState<StudentLevelExamsScreen> {
  void _openExamModal(LevelExamAttemptItem exam) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LevelExamSolverSheet(
        exam: exam,
        onSubmitted: () {
          ref.invalidate(myLevelExamsProvider);
          ref.invalidate(studentDashboardProvider);
          ref.invalidate(studentProgressProvider);
          ref.invalidate(studentCertificatesProvider);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;
    final async = ref.watch(myLevelExamsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Level Exams'),
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(myLevelExamsProvider);
              await ref.read(myLevelExamsProvider.future);
            },
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (exams) => ListView(
                padding: const EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  EngrewSpacing.sm,
                  EngrewSpacing.lg,
                  64,
                ),
                children: [
                  if (exams.isEmpty)
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(EngrewSpacing.xxl),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.quiz_outlined,
                            size: 44,
                            color: EngrewColors.teal400,
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          Text(
                            'No level exams unlocked yet.',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your instructor or admin will open your next level exam when ready.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    )
                  else
                    for (final exam in exams)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EngrewSpacing.sm,
                        ),
                        child: LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 22,
                          padding: const EdgeInsets.all(EngrewSpacing.md),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: const Color(0xFFD4AF37)
                                      .withValues(alpha: 0.18),
                                ),
                                child: Text(
                                  exam.levelCode,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: EngrewColors.goldText(
                                      theme.brightness,
                                    ),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: EngrewSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      exam.localizedTitle(localeCode),
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      exam.score != null
                                          ? '${exam.status} · Score: ${exam.score}% (${exam.passed == true ? 'Passed' : 'Not Passed'})'
                                          : '${exam.status} · ${exam.questions.length} questions · Pass ${exam.passingScore}%',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (exam.canAttempt)
                                FilledButton(
                                  onPressed: () => _openExamModal(exam),
                                  child: const Text('Start'),
                                )
                              else
                                Icon(
                                  exam.passed == true
                                      ? Icons.verified_rounded
                                      : Icons.check_circle_outline_rounded,
                                  color: exam.passed == true
                                      ? EngrewColors.liveLight
                                      : EngrewColors.teal400,
                                ),
                            ],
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

class _LevelExamSolverSheet extends ConsumerStatefulWidget {
  const _LevelExamSolverSheet({required this.exam, required this.onSubmitted});

  final LevelExamAttemptItem exam;
  final VoidCallback onSubmitted;

  @override
  ConsumerState<_LevelExamSolverSheet> createState() =>
      _LevelExamSolverSheetState();
}

class _LevelExamSolverSheetState extends ConsumerState<_LevelExamSolverSheet> {
  final Map<String, dynamic> _answers = {};
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(studentExtrasRepositoryProvider)
          .submitLevelExam(attemptId: widget.exam.id, answers: _answers);
      widget.onSubmitted();
      if (mounted) {
        final passed = result['passed'] == true;
        final score = result['score'];
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              passed
                  ? 'Congratulations! You scored $score% and advanced to the next level!'
                  : 'Exam completed. Score: $score% (Passing score: ${widget.exam.passingScore}%).',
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider).languageCode;
    final sheetBg = isDark ? const Color(0xFF061A22) : Colors.white;

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.exam.localizedTitle(localeCode),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Pass mark: ${widget.exam.passingScore}% · 1 attempt',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: EngrewColors.mutedText(theme.brightness),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                itemCount: widget.exam.questions.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: EngrewSpacing.md),
                itemBuilder: (_, idx) {
                  final q = widget.exam.questions[idx];
                  final qId = (q['id'] ?? idx.toString()).toString();
                  final prompt =
                      (localeCode == 'he' &&
                                  (q['questionHe'] ?? '').toString().isNotEmpty
                              ? q['questionHe']
                              : (q['questionEn'] ??
                                    q['question'] ??
                                    q['prompt'] ??
                                    'Question'))
                          .toString();
                  final options = q['options'] is List
                      ? (q['options'] as List).map((e) => e.toString()).toList()
                      : const <String>[];

                  return LiquidGlassSurface(
                    forceGlass: true,
                    borderRadius: 18,
                    padding: const EdgeInsets.all(EngrewSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${idx + 1}. $prompt',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.sm),
                        if (options.isNotEmpty)
                          for (final opt in options)
                            RadioListTile<String>(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(opt),
                              value: opt,
                              groupValue: _answers[qId]?.toString(),
                              onChanged: (v) =>
                                  setState(() => _answers[qId] = v),
                            )
                        else
                          TextField(
                            onChanged: (v) => _answers[qId] = v,
                            decoration: const InputDecoration(
                              hintText: 'Write your answer...',
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: EngrewSpacing.md),
            EngrewButton(
              label: 'Submit Exam',
              variant: EngrewButtonVariant.accent,
              isLoading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
