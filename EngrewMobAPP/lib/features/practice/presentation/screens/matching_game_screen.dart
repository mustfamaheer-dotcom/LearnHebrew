import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// Native 2-Column Matching Pairs Game Engine (`S23`) submitting delta XP
/// to `POST /api/v1/games/:id/play`.
class MatchingGameScreen extends ConsumerStatefulWidget {
  const MatchingGameScreen({super.key, required this.game});

  final GameItem game;

  @override
  ConsumerState<MatchingGameScreen> createState() => _MatchingGameScreenState();
}

class _MatchingGameScreenState extends ConsumerState<MatchingGameScreen> {
  late final List<FlashcardEntry> _pairs = widget.game.extractFlashcards();
  late final List<int> _rightOrder = List<int>.generate(_pairs.length, (i) => i)
    ..shuffle();

  final Set<int> _matched = {};
  int? _selectedLeft;
  int _mistakes = 0;
  bool _submitting = false;

  void _pickRight(int originalIndex) {
    final left = _selectedLeft;
    if (left == null || _matched.contains(originalIndex)) return;

    if (left == originalIndex) {
      HapticFeedback.lightImpact();
      setState(() {
        _matched.add(left);
        _selectedLeft = null;
      });
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _mistakes++;
        _selectedLeft = null;
      });
    }
  }

  Future<void> _finish() async {
    final score = _pairs.isEmpty
        ? 100
        : (100 - (_mistakes * 10)).clamp(50, 100);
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
    final allMatched = _matched.length == _pairs.length;

    return Scaffold(
      appBar: AppBar(title: Text(widget.game.title)),
      body: Padding(
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: ListView.separated(
                      itemCount: _pairs.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: EngrewSpacing.sm),
                      itemBuilder: (_, i) {
                        final done = _matched.contains(i);
                        final active = _selectedLeft == i;
                        return _MatchTile(
                          text: _pairs[i].front,
                          done: done,
                          active: active,
                          onTap: done
                              ? null
                              : () => setState(() => _selectedLeft = i),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: EngrewSpacing.md),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _rightOrder.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: EngrewSpacing.sm),
                      itemBuilder: (_, pos) {
                        final orig = _rightOrder[pos];
                        final done = _matched.contains(orig);
                        return _MatchTile(
                          text: _pairs[orig].back,
                          done: done,
                          active: false,
                          onTap: done ? null : () => _pickRight(orig),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: EngrewSpacing.md),
            EngrewButton(
              label: l10n.finishGame,
              variant: EngrewButtonVariant.accent,
              isLoading: _submitting,
              onPressed: allMatched ? _finish : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.text,
    required this.done,
    required this.active,
    required this.onTap,
  });

  final String text;
  final bool done;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(EngrewRadii.md),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.all(EngrewSpacing.md),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done
              ? EngrewColors.liveLight.withValues(alpha: 0.16)
              : active
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(EngrewRadii.md),
          border: Border.all(
            color: done
                ? EngrewColors.liveLight
                : active
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: active || done ? 1.5 : 1,
          ),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            decoration: done ? TextDecoration.lineThrough : null,
          ),
        ),
      ),
    );
  }
}
