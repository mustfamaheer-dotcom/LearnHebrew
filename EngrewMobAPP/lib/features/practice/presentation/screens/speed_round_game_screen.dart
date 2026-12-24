import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../../domain/entities/practice_models.dart';
import '../providers/practice_providers.dart';

/// 45-Second Speed Round Sprint (`S26`) with combo streak multiplier.
class SpeedRoundGameScreen extends ConsumerStatefulWidget {
  const SpeedRoundGameScreen({super.key, required this.game});

  final GameItem game;

  @override
  ConsumerState<SpeedRoundGameScreen> createState() =>
      _SpeedRoundGameScreenState();
}

class _SpeedRoundGameScreenState extends ConsumerState<SpeedRoundGameScreen> {
  static const int _roundSeconds = 45;
  int _secondsLeft = _roundSeconds;
  int _streak = 0;
  int _correct = 0;
  int _index = 0;
  bool _submitting = false;
  Timer? _timer;

  late final List<Map<String, dynamic>> _questions = () {
    final raw =
        widget.game.configJson['questions'] ?? widget.game.configJson['items'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        _finish();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pick(String option, String correctAnswer) {
    if (_submitting) return;
    if (option == correctAnswer) {
      HapticFeedback.lightImpact();
      _correct++;
      _streak++;
    } else {
      HapticFeedback.heavyImpact();
      _streak = 0;
    }
    if (_index >= _questions.length - 1) {
      _finish();
    } else {
      setState(() => _index++);
    }
  }

  Future<void> _finish() async {
    if (_submitting) return;
    _timer?.cancel();
    setState(() => _submitting = true);
    final score = _questions.isEmpty
        ? 100
        : ((_correct / _questions.length) * 100).round().clamp(0, 100);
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
    final theme = Theme.of(context);
    final q = _questions.isNotEmpty ? _questions[_index] : null;
    final options = q != null && q['options'] is List
        ? (q['options'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    final answer = (q?['correctAnswer'] ?? q?['answer'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.game.title} · ${_secondsLeft}s'),
        actions: [
          if (_streak >= 2)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: Center(
                child: Chip(
                  label: Text('${_streak >= 4 ? 3 : 2}x'),
                  backgroundColor: EngrewColors.olive500.withValues(alpha: 0.2),
                  side: BorderSide.none,
                ),
              ),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(EngrewSpacing.xl),
        child: q == null
            ? Center(
                child: FilledButton(
                  onPressed: _finish,
                  child: const Text('Finish'),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(value: _secondsLeft / _roundSeconds),
                  const SizedBox(height: EngrewSpacing.xxl),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(EngrewSpacing.xl),
                      child: Text(
                        (q['prompt'] ?? q['question'] ?? '').toString(),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                  ),
                  const SizedBox(height: EngrewSpacing.xl),
                  for (final opt in options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: EngrewSpacing.sm),
                      child: FilledButton.tonal(
                        onPressed: () => _pick(opt, answer),
                        child: Padding(
                          padding: const EdgeInsets.all(EngrewSpacing.md),
                          child: Text(opt),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
