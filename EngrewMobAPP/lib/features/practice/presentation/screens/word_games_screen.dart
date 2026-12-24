import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../../student_core/presentation/providers/student_core_providers.dart';
import '../../domain/entities/practice_models.dart';
import '../providers/practice_providers.dart';

/// Shared native runner for both **`SENTENCE_BUILDER` (`S24`)** and
/// **`WORD_SCRAMBLE` (`S25`)** chip-assembly drills.
class WordAssemblyGameScreen extends ConsumerStatefulWidget {
  const WordAssemblyGameScreen({super.key, required this.game});

  final GameItem game;

  @override
  ConsumerState<WordAssemblyGameScreen> createState() =>
      _WordAssemblyGameScreenState();
}

class _WordAssemblyGameScreenState
    extends ConsumerState<WordAssemblyGameScreen> {
  late final bool _isScramble = widget.game.gameType == 'WORD_SCRAMBLE';
  late final List<Map<String, dynamic>> _items = () {
    final raw =
        widget.game.configJson['sentences'] ??
        widget.game.configJson['words'] ??
        widget.game.configJson['items'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw.whereType<Map<String, dynamic>>().toList(growable: false);
  }();

  int _index = 0;
  int _correct = 0;
  bool _submitting = false;
  List<String> _pool = [];
  final List<String> _picked = [];

  @override
  void initState() {
    super.initState();
    _prepareCurrent();
  }

  void _prepareCurrent() {
    _picked.clear();
    if (_items.isEmpty) {
      _pool = [];
      return;
    }
    final target = _targetText(_items[_index]);
    _pool = (_isScramble ? target.split('') : target.split(RegExp(r'\s+')))
      ..removeWhere((e) => e.isEmpty)
      ..shuffle();
  }

  String _targetText(Map<String, dynamic> item) =>
      (item['sentence'] ?? item['word'] ?? item['hebrew'] ?? '')
          .toString()
          .trim();

  String _promptText(Map<String, dynamic> item) =>
      (item['translation'] ?? item['meaning'] ?? item['hint'] ?? 'Assemble')
          .toString();

  Future<void> _checkAndAdvance() async {
    final item = _items[_index];
    final built = _picked.join(_isScramble ? '' : ' ');
    if (built.trim() == _targetText(item)) {
      HapticFeedback.lightImpact();
      _correct++;
    } else {
      HapticFeedback.heavyImpact();
    }

    if (_index >= _items.length - 1) {
      await _finish();
    } else {
      setState(() {
        _index++;
        _prepareCurrent();
      });
    }
  }

  Future<void> _finish() async {
    final score = _items.isEmpty
        ? 100
        : ((_correct / _items.length) * 100).round().clamp(0, 100);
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

    if (_items.isEmpty) {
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

    final item = _items[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.game.title} (${_index + 1}/${_items.length})'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(EngrewSpacing.lg),
                child: Text(
                  _promptText(item),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            Container(
              constraints: const BoxConstraints(minHeight: 84),
              padding: const EdgeInsets.all(EngrewSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(EngrewRadii.md),
              ),
              child: Wrap(
                spacing: EngrewSpacing.sm,
                runSpacing: EngrewSpacing.sm,
                children: [
                  for (var i = 0; i < _picked.length; i++)
                    InputChip(
                      label: Text(_picked[i]),
                      onDeleted: () => setState(() {
                        final removed = _picked.removeAt(i);
                        _pool.add(removed);
                      }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: EngrewSpacing.xl),
            Wrap(
              spacing: EngrewSpacing.sm,
              runSpacing: EngrewSpacing.sm,
              children: [
                for (var i = 0; i < _pool.length; i++)
                  ActionChip(
                    label: Text(_pool[i]),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        final ch = _pool.removeAt(i);
                        _picked.add(ch);
                      });
                    },
                  ),
              ],
            ),
            const Spacer(),
            EngrewButton(
              label: _index >= _items.length - 1
                  ? l10n.finishGame
                  : l10n.confirm,
              variant: EngrewButtonVariant.accent,
              isLoading: _submitting,
              onPressed: _picked.isEmpty ? null : _checkAndAdvance,
            ),
          ],
        ),
      ),
    );
  }
}
