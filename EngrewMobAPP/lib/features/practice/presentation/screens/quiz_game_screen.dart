import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../../domain/entities/practice_models.dart';
import '../providers/practice_providers.dart';

/// Native Multiple-Choice Quiz Runner (`S22`) submitting anti-farming XP
/// to `POST /api/v1/games/:id/play`.
class QuizGameScreen extends ConsumerStatefulWidget {
  const QuizGameScreen({super.key, required this.game});

  final GameItem game;

  @override
  ConsumerState<QuizGameScreen> createState() => _QuizGameScreenState();
}

class _QuizGameScreenState extends ConsumerState<QuizGameScreen> {
  int _index = 0;
  int _correct = 0;
  String? _picked;
  bool _submitting = false;

  late final List<Map<String, dynamic>> _questions = () {
    final raw =
        widget.game.configJson['questions'] ?? widget.game.configJson['items'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }();

  Future<void> _finish() async {
    final score = _questions.isEmpty
        ? 100
        : ((_correct / _questions.length) * 100).round();
    setState(() => _submitting = true);
    try {
      final xp = await ref
          .read(practiceRepositoryProvider)
          .submitGamePlay(gameId: widget.game.id, score: score);
      ref.invalidate(studentDashboardProvider);
      ref.invalidate(myCoinsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).gameXpAwarded(xp)),
          ),
        );
        context.pop();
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

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.game.title)),
        body: Center(
          child: EngrewButton(
            label: l10n.finishGame,
            isLoading: _submitting,
            onPressed: _finish,
          ),
        ),
      );
    }

    final q = _questions[_index];
    final prompt = (q['prompt'] ?? q['question'] ?? q['word'] ?? '').toString();
    final options = q['options'] is List
        ? (q['options'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    final answer = (q['correctAnswer'] ?? q['answer'] ?? '').toString();
    final isLast = _index >= _questions.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.game.title} (${_index + 1}/${_questions.length})',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(EngrewSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / _questions.length,
              borderRadius: BorderRadius.circular(EngrewRadii.pill),
            ),
            const SizedBox(height: EngrewSpacing.xxl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(EngrewSpacing.xl),
                child: Text(
                  prompt,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
            ),
            const SizedBox(height: EngrewSpacing.xl),
            for (final opt in options)
              Padding(
                padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(EngrewSpacing.lg),
                    side: BorderSide(
                      color: _picked == null
                          ? theme.colorScheme.outline
                          : opt == answer
                          ? EngrewColors.liveLight
                          : opt == _picked
                          ? theme.colorScheme.error
                          : theme.colorScheme.outline,
                      width:
                          _picked != null && (opt == answer || opt == _picked)
                          ? 2
                          : 1,
                    ),
                  ),
                  onPressed: _picked != null
                      ? null
                      : () {
                          setState(() {
                            _picked = opt;
                            if (opt == answer) _correct++;
                          });
                        },
                  child: Text(opt, style: theme.textTheme.titleMedium),
                ),
              ),
            const Spacer(),
            EngrewButton(
              label: isLast ? l10n.finishGame : l10n.confirm,
              isLoading: _submitting,
              onPressed: _picked == null
                  ? null
                  : () {
                      if (!isLast) {
                        setState(() {
                          _index++;
                          _picked = null;
                        });
                      } else {
                        _finish();
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }
}
