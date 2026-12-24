import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/placement_test_repository.dart';

/// Guest-accessible Adaptive Placement Assessment (`S03`–`S05`):
/// - Assessment selector & lead form
/// - Live adaptive question runner with `maxMistakes` early-stop protection
/// - CEFR Result reveal (`A1`–`C2`)
class PlacementTestScreen extends ConsumerStatefulWidget {
  const PlacementTestScreen({super.key});

  @override
  ConsumerState<PlacementTestScreen> createState() =>
      _PlacementTestScreenState();
}

class _PlacementTestScreenState extends ConsumerState<PlacementTestScreen> {
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  PlacementAssessmentItem? _selectedAssessment;
  List<PlacementQuestionItem> _questions = const [];
  final List<Map<String, dynamic>> _answers = [];
  PlacementResult? _result;

  int _qIndex = 0;
  int _mistakes = 0;
  bool _loading = false;
  DateTime? _startedAt;

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _start(PlacementAssessmentItem assessment) async {
    if (_firstCtrl.text.trim().isEmpty ||
        _lastCtrl.text.trim().isEmpty ||
        !_emailCtrl.text.contains('@') ||
        _phoneCtrl.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in name, valid email, and phone number.'),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final questions = await ref
          .read(placementTestRepositoryProvider)
          .fetchQuestions(assessment.id);
      if (questions.isEmpty) {
        throw const NotFoundFailure(message: 'No questions found.');
      }
      setState(() {
        _selectedAssessment = assessment;
        _questions = questions;
        _answers.clear();
        _qIndex = 0;
        _mistakes = 0;
        _startedAt = DateTime.now();
      });
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _answer(String optionKey) async {
    final assessment = _selectedAssessment!;
    final q = _questions[_qIndex];
    _answers.add({
      'questionId': q.id,
      'orderNumber': q.orderNumber,
      'selectedOption': optionKey,
    });

    setState(() => _loading = true);
    try {
      final isCorrect = await ref
          .read(placementTestRepositoryProvider)
          .checkAnswer(
            assessmentId: assessment.id,
            questionId: q.id,
            orderNumber: q.orderNumber,
            selectedOption: optionKey,
          );
      if (!isCorrect) _mistakes++;

      final reachedEnd =
          _qIndex >= _questions.length - 1 ||
          _mistakes >= assessment.maxMistakes;
      if (reachedEnd) {
        final elapsed = DateTime.now()
            .difference(_startedAt ?? DateTime.now())
            .inSeconds;
        final res = await ref
            .read(placementTestRepositoryProvider)
            .submit(
              assessmentId: assessment.id,
              firstName: _firstCtrl.text,
              lastName: _lastCtrl.text,
              email: _emailCtrl.text,
              phone: _phoneCtrl.text,
              nativeLanguage: ref.read(localeProvider).languageCode,
              timeSpentSeconds: elapsed,
              answers: _answers,
            );
        setState(() => _result = res);
      } else {
        setState(() => _qIndex++);
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localeCode = ref.watch(localeProvider).languageCode;

    if (_result != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Placement Result')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(EngrewSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [EngrewColors.teal700, EngrewColors.teal950],
                    ),
                  ),
                  child: Text(
                    _result!.evaluatedLevel,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: EngrewColors.olive300,
                    ),
                  ),
                ),
                const SizedBox(height: EngrewSpacing.lg),
                Text(
                  'CEFR Level: ${_result!.evaluatedLevel}',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: EngrewSpacing.xs),
                Text(
                  'Score: ${_result!.score} / ${_result!.totalQuestions}',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: EngrewSpacing.xl),
                EngrewButton(
                  label: 'Back to Explore',
                  onPressed: () => context.go(AppRoutes.explore),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_questions.isNotEmpty && _selectedAssessment != null) {
      final q = _questions[_qIndex];
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Q${_qIndex + 1}/${_questions.length} · Mistakes: $_mistakes/${_selectedAssessment!.maxMistakes}',
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(EngrewSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(value: (_qIndex + 1) / _questions.length),
              const SizedBox(height: EngrewSpacing.xl),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(EngrewSpacing.xl),
                  child: Text(
                    q.questionText,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: EngrewSpacing.lg),
              for (final entry in q.options.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(EngrewSpacing.lg),
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    onPressed: _loading ? null : () => _answer(entry.key),
                    child: Text('${entry.key}. ${entry.value}'),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final assessmentsAsync = ref.watch(placementAssessmentsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Placement Test')),
      body: ListView(
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(EngrewSpacing.lg),
              child: Column(
                children: [
                  TextField(
                    controller: _firstCtrl,
                    decoration: const InputDecoration(labelText: 'First Name'),
                  ),
                  const SizedBox(height: EngrewSpacing.sm),
                  TextField(
                    controller: _lastCtrl,
                    decoration: const InputDecoration(labelText: 'Last Name'),
                  ),
                  const SizedBox(height: EngrewSpacing.sm),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: EngrewSpacing.sm),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: EngrewSpacing.lg),
          assessmentsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Text(err.toString()),
            data: (items) => Column(
              children: [
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                    child: Card(
                      child: ListTile(
                        title: Text(a.localizedTitle(localeCode)),
                        subtitle: Text(
                          '${a.targetLanguage.toUpperCase()} · ${a.durationMinutes} min · max ${a.maxMistakes} mistakes',
                        ),
                        trailing: FilledButton(
                          onPressed: _loading ? null : () => _start(a),
                          child: const Text('Start'),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
