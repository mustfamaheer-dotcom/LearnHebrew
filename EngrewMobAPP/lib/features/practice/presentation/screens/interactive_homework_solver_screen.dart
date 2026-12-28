import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/api_error_parser.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';

/// Full-parity **Liquid Glass** Interactive Reading-Comprehension Homework
/// Solver (`S18`) matching `GET /homework/:id/solve` and
/// `POST /homework/:id/submit-interactive`:
/// - Restores previously submitted answers in review mode
/// - Shows per-question Correct / Incorrect badges, correct answer, and explanations
/// - Prompts confirmation before submitting with unanswered questions
class InteractiveHomeworkSolverScreen extends ConsumerStatefulWidget {
  const InteractiveHomeworkSolverScreen({super.key, required this.homeworkId});

  final String homeworkId;

  @override
  ConsumerState<InteractiveHomeworkSolverScreen> createState() =>
      _InteractiveHomeworkSolverScreenState();
}

class _InteractiveHomeworkSolverScreenState
    extends ConsumerState<InteractiveHomeworkSolverScreen> {
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  Map<String, dynamic>? _homework;
  Map<String, dynamic>? _interactive;
  final Map<String, String> _answers = {};
  double? _scorePercentage;
  int? _score;
  int? _maxScore;
  bool _isSubmitted = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.get<Map<String, dynamic>>(
        ApiEndpoints.homeworkSolve(widget.homeworkId),
      );
      final hw = response.data?['homework'] as Map<String, dynamic>?;
      final status = (hw?['status'] ?? '').toString();
      final submitted = status == 'SUBMITTED' || status == 'REVIEWED';
      final savedAnswers = hw?['submittedAnswers'];

      _answers.clear();
      if (savedAnswers is Map) {
        savedAnswers.forEach((k, v) {
          if (v != null) _answers[k.toString()] = v.toString();
        });
      }

      setState(() {
        _homework = hw;
        _interactive =
            response.data?['interactiveData'] as Map<String, dynamic>?;
        _scorePercentage = (hw?['percentage'] as num?)?.toDouble();
        _score = (hw?['score'] as num?)?.toInt();
        _maxScore = (hw?['maxScore'] as num?)?.toInt();
        _isSubmitted = submitted;
        _loading = false;
      });
    } on DioException catch (err) {
      final failure = ApiErrorParser.fromDioException(err);
      setState(() {
        _error = failure.message;
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final questions = (_interactive?['questions'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final answeredCount = _answers.values
        .where((v) => v.trim().isNotEmpty)
        .length;

    if (answeredCount < questions.length) {
      final proceed = await showEngrewGlassConfirmDialog(
        context: context,
        title: 'Submit Homework?',
        message:
            'You have answered $answeredCount of ${questions.length} questions. Submit anyway?',
        confirmLabel: 'Submit Now',
        cancelLabel: 'Keep Solving',
        icon: Icons.assignment_turned_in_outlined,
      );
      if (proceed != true || !mounted) return;
    }

    setState(() => _submitting = true);
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.post<Map<String, dynamic>>(
        ApiEndpoints.homeworkSubmitInteractive(widget.homeworkId),
        data: {'answers': _answers},
      );
      ref.invalidate(studentDashboardProvider);
      final pct =
          (response.data?['percentage'] ??
                  (response.data?['homework'] is Map
                      ? (response.data!['homework'] as Map)['percentage']
                      : null))
              as num?;
      final sc = response.data?['score'] as num?;
      final maxSc = response.data?['maxScore'] as num?;
      setState(() {
        _scorePercentage = pct?.toDouble() ?? 100;
        _score = sc?.toInt();
        _maxScore = maxSc?.toInt();
        _isSubmitted = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)
                  .homeworkSubmittedScore((_scorePercentage ?? 0).round()),
            ),
          ),
        );
      }
    } on DioException catch (err) {
      final failure = ApiErrorParser.fromDioException(err);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      }
    } on AppFailure catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err.message)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final questions = (_interactive?['questions'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final title =
        (_interactive?['title'] ??
                _homework?['title'] ??
                l10n.practiceHomeworkTab)
            .toString();

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!))
              : _interactive == null
              ? const Center(child: Text('No interactive template attached.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.sm,
                    EngrewSpacing.lg,
                    64,
                  ),
                  children: [
                    if (_scorePercentage != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EngrewSpacing.md,
                        ),
                        child: LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(EngrewSpacing.md),
                          child: Row(
                            children: [
                              Icon(
                                (_scorePercentage ?? 0) >= 70
                                    ? Icons.emoji_events_rounded
                                    : Icons.info_outline_rounded,
                                color: (_scorePercentage ?? 0) >= 70
                                    ? EngrewColors.liveLight
                                    : const Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _score != null && _maxScore != null
                                      ? 'Score: $_score / $_maxScore (${_scorePercentage!.round()}%)'
                                      : l10n.homeworkSubmittedScore(
                                          _scorePercentage!.round(),
                                        ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if ((_interactive!['readingPassage'] ?? '')
                        .toString()
                        .isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EngrewSpacing.lg,
                        ),
                        child: LiquidGlassSurface(
                          forceGlass: true,
                          borderRadius: 24,
                          padding: const EdgeInsets.all(EngrewSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (_interactive!['readingPassageTitle'] ??
                                        _interactive!['title'] ??
                                        'Reading Passage')
                                    .toString(),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: EngrewSpacing.sm),
                              Text(
                                _interactive!['readingPassage'].toString(),
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (var idx = 0; idx < questions.length; idx++)
                      _QuestionCard(
                        index: idx + 1,
                        question: questions[idx],
                        selectedAnswer:
                            _answers[questions[idx]['id'].toString()],
                        readOnly: _isSubmitted,
                        onChanged: (val) => setState(
                          () => _answers[questions[idx]['id'].toString()] = val,
                        ),
                      ),
                    const SizedBox(height: EngrewSpacing.md),
                    if (!_isSubmitted)
                      EngrewButton(
                        label: '${l10n.submitHomework} (+20 XP)',
                        icon: Icons.send_rounded,
                        variant: EngrewButtonVariant.accent,
                        isLoading: _submitting,
                        onPressed: _answers.isEmpty ? null : _submit,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.question,
    required this.selectedAnswer,
    required this.readOnly,
    required this.onChanged,
  });

  final int index;
  final Map<String, dynamic> question;
  final String? selectedAnswer;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = (question['type'] ?? 'SHORT_ANSWER').toString();
    final options = question['options'] is List
        ? (question['options'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    final correctAnswer = question['correctAnswer']?.toString();
    final explanation = question['explanation']?.toString();
    final isCorrect =
        readOnly && correctAnswer != null && selectedAnswer != null
        ? selectedAnswer!.trim().toLowerCase() ==
              correctAnswer.trim().toLowerCase()
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: EngrewSpacing.md),
      child: LiquidGlassSurface(
        forceGlass: true,
        borderRadius: 22,
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: isCorrect == true
                        ? EngrewColors.liveLight
                        : isCorrect == false
                        ? const Color(0xFFEF4444)
                        : EngrewColors.teal600,
                  ),
                  child: Text(
                    '$index',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    (question['prompt'] ?? '').toString(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isCorrect != null)
                  Icon(
                    isCorrect
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: isCorrect
                        ? EngrewColors.liveLight
                        : const Color(0xFFEF4444),
                    size: 20,
                  ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            if (type == 'TRUE_FALSE')
              Wrap(
                spacing: EngrewSpacing.sm,
                children: [
                  for (final v in const ['True', 'False'])
                    ChoiceChip(
                      label: Text(v),
                      selected:
                          (selectedAnswer ?? '').toLowerCase() ==
                          v.toLowerCase(),
                      onSelected: readOnly ? null : (_) => onChanged(v),
                    ),
                ],
              )
            else if (type == 'MULTIPLE_CHOICE' && options.isNotEmpty)
              Column(
                children: [
                  for (final opt in options)
                    RadioListTile<String>(
                      value: opt,
                      groupValue: selectedAnswer,
                      title: Text(opt),
                      contentPadding: EdgeInsets.zero,
                      onChanged: readOnly
                          ? null
                          : (v) {
                              if (v != null) onChanged(v);
                            },
                    ),
                ],
              )
            else
              TextFormField(
                initialValue: selectedAnswer,
                enabled: !readOnly,
                onChanged: onChanged,
                decoration: const InputDecoration(hintText: 'Your answer…'),
              ),
            if (readOnly && correctAnswer != null) ...[
              const Divider(height: 18),
              if (isCorrect == false)
                Text(
                  'Correct answer: $correctAnswer',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: EngrewColors.liveLight,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              if ((explanation ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    explanation!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: EngrewColors.mutedText(theme.brightness),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
