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
import '../../../../shared/widgets/engrew_button.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';

/// Interactive Reading-Comprehension Homework Solver (`S18`) matching
/// `GET /homework/:id/solve` and `POST /homework/:id/submit-interactive`.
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
  Map<String, dynamic>? _interactive;
  final Map<String, String> _answers = {};
  double? _scorePercentage;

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
      setState(() {
        _interactive =
            response.data?['interactiveData'] as Map<String, dynamic>?;
        final hw = response.data?['homework'] as Map<String, dynamic>?;
        _scorePercentage = (hw?['percentage'] as num?)?.toDouble();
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
      setState(() {
        _scorePercentage = pct?.toDouble() ?? 100;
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.practiceHomeworkTab)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : _interactive == null
          ? const Center(child: Text('No interactive template attached.'))
          : ListView(
              padding: const EdgeInsets.all(EngrewSpacing.lg),
              children: [
                if (_scorePercentage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: EngrewSpacing.md),
                    padding: const EdgeInsets.all(EngrewSpacing.md),
                    decoration: BoxDecoration(
                      color: EngrewColors.liveLight.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(EngrewRadii.md),
                    ),
                    child: Text(
                      l10n.homeworkSubmittedScore(_scorePercentage!.round()),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: EngrewColors.liveLight,
                      ),
                    ),
                  ),
                if ((_interactive!['readingPassage'] ?? '')
                    .toString()
                    .isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(EngrewSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (_interactive!['readingPassageTitle'] ??
                                    _interactive!['title'] ??
                                    '')
                                .toString(),
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: EngrewSpacing.sm),
                          Text(
                            _interactive!['readingPassage'].toString(),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: EngrewSpacing.lg),
                for (final rawQ in (_interactive!['questions'] as List? ?? []))
                  if (rawQ is Map<String, dynamic>)
                    _QuestionCard(
                      question: rawQ,
                      selectedAnswer: _answers[rawQ['id'].toString()],
                      onChanged: (val) =>
                          setState(() => _answers[rawQ['id'].toString()] = val),
                    ),
                const SizedBox(height: EngrewSpacing.md),
                EngrewButton(
                  label: l10n.submitHomework,
                  icon: Icons.send_rounded,
                  isLoading: _submitting,
                  onPressed: _submit,
                ),
              ],
            ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.selectedAnswer,
    required this.onChanged,
  });

  final Map<String, dynamic> question;
  final String? selectedAnswer;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = (question['type'] ?? 'SHORT_ANSWER').toString();
    final options = question['options'] is List
        ? (question['options'] as List).map((e) => e.toString()).toList()
        : const <String>[];

    return Padding(
      padding: const EdgeInsets.only(bottom: EngrewSpacing.md),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(EngrewSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (question['prompt'] ?? '').toString(),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: EngrewSpacing.sm),
              if (type == 'TRUE_FALSE')
                Wrap(
                  spacing: EngrewSpacing.sm,
                  children: [
                    for (final v in const ['TRUE', 'FALSE'])
                      ChoiceChip(
                        label: Text(v),
                        selected: selectedAnswer == v,
                        onSelected: (_) => onChanged(v),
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
                        onChanged: (v) {
                          if (v != null) onChanged(v);
                        },
                      ),
                  ],
                )
              else
                TextField(
                  onChanged: onChanged,
                  decoration: const InputDecoration(hintText: 'Your answer…'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
