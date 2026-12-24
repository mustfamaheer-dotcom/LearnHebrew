import 'dart:math' as math;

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

/// Interactive 3D Flashcard & Pronunciation Runner (`S21`) wired to the
/// backend anti-farming XP endpoint `POST /api/v1/games/:id/play`.
class FlashcardGameScreen extends ConsumerStatefulWidget {
  const FlashcardGameScreen({super.key, required this.game});

  final GameItem game;

  @override
  ConsumerState<FlashcardGameScreen> createState() =>
      _FlashcardGameScreenState();
}

class _FlashcardGameScreenState extends ConsumerState<FlashcardGameScreen> {
  int _index = 0;
  bool _flipped = false;
  int _knownCount = 0;
  bool _submitting = false;

  late final List<FlashcardEntry> _cards = widget.game.extractFlashcards();

  Future<void> _finish() async {
    final score = _cards.isEmpty
        ? 100
        : ((_knownCount / _cards.length) * 100).round();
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

    if (_cards.isEmpty) {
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

    final card = _cards[_index];
    final isLast = _index >= _cards.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.game.title} (${_index + 1}/${_cards.length})'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(EngrewSpacing.xl),
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / _cards.length,
              borderRadius: BorderRadius.circular(EngrewRadii.pill),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _flipped = !_flipped);
              },
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: _flipped ? 1 : 0),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  final angle = value * math.pi;
                  final showBack = value > 0.5;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    child: Container(
                      width: double.infinity,
                      height: 260,
                      padding: const EdgeInsets.all(EngrewSpacing.xxl),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(EngrewRadii.xl),
                        gradient: LinearGradient(
                          colors: showBack
                              ? const [
                                  EngrewColors.olive600,
                                  EngrewColors.olive800,
                                ]
                              : const [
                                  EngrewColors.teal800,
                                  EngrewColors.teal950,
                                ],
                        ),
                      ),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: showBack
                            ? Matrix4.rotationY(math.pi)
                            : Matrix4.identity(),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              showBack ? card.back : card.front,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            if (!showBack &&
                                (card.transliteration ?? '').isNotEmpty) ...[
                              const SizedBox(height: EngrewSpacing.sm),
                              Text(
                                card.transliteration!,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: EngrewColors.teal200,
                                ),
                              ),
                            ],
                            const SizedBox(height: EngrewSpacing.lg),
                            Text(
                              l10n.flipCardHint,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: EngrewButton(
                    label: l10n.retry,
                    variant: EngrewButtonVariant.tonal,
                    onPressed: () {
                      if (!isLast) {
                        setState(() {
                          _index++;
                          _flipped = false;
                        });
                      } else {
                        _finish();
                      }
                    },
                  ),
                ),
                const SizedBox(width: EngrewSpacing.md),
                Expanded(
                  child: EngrewButton(
                    label: isLast ? l10n.finishGame : l10n.confirm,
                    variant: EngrewButtonVariant.accent,
                    isLoading: _submitting,
                    onPressed: () {
                      _knownCount++;
                      if (!isLast) {
                        setState(() {
                          _index++;
                          _flipped = false;
                        });
                      } else {
                        _finish();
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
