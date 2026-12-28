import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/placement_test_repository.dart';

/// Modern **iOS 26 Liquid Glass** Guest Adaptive Placement Test (`S03`–`S05`)
/// matching the website's adaptive logic (`maxMistakes` early stop, CEFR
/// level progression, instant answer feedback, and CEFR result reveal).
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
  String? _selectedKey;
  bool? _lastWasCorrect;
  DateTime? _startedAt;
  Timer? _countdownTimer;
  int _secondsLeft = 20 * 60;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _startCountdown(int durationMinutes) {
    _countdownTimer?.cancel();
    _secondsLeft = durationMinutes * 60;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
        _submitExam();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String _formatTimer(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _submitExam() async {
    final assessment = _selectedAssessment;
    if (assessment == null || _result != null) return;
    _countdownTimer?.cancel();
    setState(() => _loading = true);
    try {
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
      if (mounted) {
        setState(() {
          _result = res;
          _selectedKey = null;
          _lastWasCorrect = null;
        });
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

  Future<void> _start(PlacementAssessmentItem assessment) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_firstCtrl.text.trim().isEmpty ||
        _lastCtrl.text.trim().isEmpty ||
        !_emailCtrl.text.contains('@') ||
        _phoneCtrl.text.trim().length < 6) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill in your name, a valid email, and phone number.',
          ),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final repo = ref.read(placementTestRepositoryProvider);
      final eligibility = await repo.checkEligibility(
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        assessmentId: assessment.id,
      );
      if (!eligibility.eligible) {
        final lvl = eligibility.evaluatedLevel ?? 'A1';
        throw ServerFailure(
          message:
              eligibility.message ??
              'You have already completed this test (Evaluated Level: $lvl). Only 1 attempt is allowed.',
        );
      }

      final questions = await repo.fetchQuestions(assessment.id);
      if (questions.isEmpty) {
        throw const NotFoundFailure(message: 'No questions found.');
      }
      HapticFeedback.lightImpact();
      setState(() {
        _selectedAssessment = assessment;
        _questions = questions;
        _answers.clear();
        _qIndex = 0;
        _mistakes = 0;
        _selectedKey = null;
        _lastWasCorrect = null;
        _startedAt = DateTime.now();
      });
      _startCountdown(assessment.durationMinutes);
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
    if (_loading || _selectedKey != null) return;
    final assessment = _selectedAssessment!;
    final q = _questions[_qIndex];
    _answers.add({
      'questionId': q.id,
      'orderNumber': q.orderNumber,
      'selectedOption': optionKey,
    });

    setState(() {
      _loading = true;
      _selectedKey = optionKey;
    });
    try {
      final isCorrect = await ref
          .read(placementTestRepositoryProvider)
          .checkAnswer(
            assessmentId: assessment.id,
            questionId: q.id,
            orderNumber: q.orderNumber,
            selectedOption: optionKey,
          );
      HapticFeedback.selectionClick();
      if (!isCorrect) _mistakes++;

      if (mounted) {
        setState(() => _lastWasCorrect = isCorrect);
      }
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;

      final reachedEnd =
          _qIndex >= _questions.length - 1 ||
          _mistakes >= assessment.maxMistakes;
      if (reachedEnd) {
        await _submitExam();
      } else {
        setState(() {
          _qIndex++;
          _selectedKey = null;
          _lastWasCorrect = null;
        });
      }
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _selectedKey = null;
          _lastWasCorrect = null;
        });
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
    final isDark = theme.brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider).languageCode;

    // 1. CEFR Result Reveal Screen
    if (_result != null) {
      final res = _result!;
      final pct = res.totalQuestions > 0
          ? ((res.score / res.totalQuestions) * 100).round()
          : 0;
      return Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Placement Result'),
        ),
        body: SizedBox.expand(
          child: EngrewAmbientBackdrop(
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(EngrewSpacing.xl),
                  child: LiquidGlassSurface(
                    forceGlass: true,
                    borderRadius: 30,
                    padding: const EdgeInsets.all(EngrewSpacing.xxl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 118,
                          height: 118,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                EngrewColors.teal600,
                                EngrewColors.teal950,
                              ],
                            ),
                            border: Border.all(
                              color: const Color(0xFFD4AF37),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFD4AF37)
                                    .withValues(alpha: 0.35),
                                blurRadius: 28,
                              ),
                            ],
                          ),
                          child: Text(
                            res.evaluatedLevel,
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: const Color(0xFFF6DE96),
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),
                        Text(
                          'Your Level: ${res.evaluatedLevel}',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Score: ${res.score} / ${res.totalQuestions} ($pct%)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: EngrewColors.goldText(theme.brightness),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (res.stoppedEarly) ...[
                          const SizedBox(height: EngrewSpacing.sm),
                          Text(
                            'The adaptive test concluded early once it accurately identified your level.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: EngrewColors.mutedText(theme.brightness),
                            ),
                          ),
                        ],
                        const SizedBox(height: EngrewSpacing.xl),
                        EngrewButton(
                          label: 'Back to Sign In',
                          icon: Icons.login_rounded,
                          variant: EngrewButtonVariant.accent,
                          onPressed: () => context.go(AppRoutes.login),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 2. Live Adaptive Question Runner
    if (_questions.isNotEmpty && _selectedAssessment != null) {
      final assessment = _selectedAssessment!;
      final q = _questions[_qIndex];
      final progress = (_qIndex + 1) / _questions.length;

      final targetLang = assessment.targetLanguage.toLowerCase();
      final examDir = (targetLang == 'he' || targetLang == 'ar')
          ? TextDirection.rtl
          : TextDirection.ltr;

      return Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('Question ${_qIndex + 1} of ${_questions.length}'),
          actions: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              margin: const EdgeInsetsDirectional.only(end: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(EngrewRadii.pill),
                color: _secondsLeft < 120
                    ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : EngrewColors.teal900.withValues(alpha: 0.08)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: _secondsLeft < 120
                        ? const Color(0xFFEF4444)
                        : EngrewColors.teal400,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatTimer(_secondsLeft),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: _secondsLeft < 120
                          ? const Color(0xFFEF4444)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < assessment.maxMistakes; i++)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _mistakes
                            ? const Color(0xFFEF4444)
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : EngrewColors.teal900.withValues(
                                      alpha: 0.16,
                                    )),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        body: SizedBox.expand(
          child: EngrewAmbientBackdrop(
            child: SafeArea(
              child: Directionality(
                textDirection: examDir,
                child: ListView(
                  padding: const EdgeInsets.all(EngrewSpacing.lg),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(EngrewRadii.pill),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : EngrewColors.teal900.withValues(alpha: 0.1),
                        valueColor: const AlwaysStoppedAnimation(
                          EngrewColors.olive500,
                        ),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.xl),

                    // Question Glass Card
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 26,
                      padding: const EdgeInsets.all(EngrewSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                EngrewRadii.pill,
                              ),
                              color: EngrewColors.teal500.withValues(
                                alpha: 0.16,
                              ),
                            ),
                            child: Text(
                              'Level ${q.level}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isDark
                                    ? EngrewColors.teal300
                                    : EngrewColors.teal800,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          Text(
                            q.questionText,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.lg),

                    // Interactive Option Cards
                    for (final entry in q.options.entries)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: EngrewSpacing.sm,
                        ),
                        child: _OptionGlassTile(
                          optionKey: entry.key,
                          label: entry.value,
                          isSelected: _selectedKey == entry.key,
                          isCorrect: _selectedKey == entry.key
                              ? _lastWasCorrect
                              : null,
                          onTap: () => _answer(entry.key),
                        ),
                      ),
                    const SizedBox(height: EngrewSpacing.xs),
                    // "I don't know" honest adaptive option
                    _OptionGlassTile(
                      optionKey: '?',
                      label: targetLang == 'he'
                          ? 'אינני יודע / לא בטוח'
                          : targetLang == 'ar'
                          ? 'لا أعرف'
                          : "I don't know",
                      isSelected: _selectedKey == 'DONT_KNOW',
                      isCorrect: _selectedKey == 'DONT_KNOW' ? false : null,
                      onTap: () => _answer('DONT_KNOW'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 3. Modern Liquid Glass Intro + Lead Form + Assessment Cards
    final assessmentsAsync = ref.watch(placementAssessmentsProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Placement Test'),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                EngrewSpacing.lg,
                EngrewSpacing.sm,
                EngrewSpacing.lg,
                EngrewSpacing.xxxl,
              ),
              children: [
                // Hero Banner
                LiquidGlassSurface(
                  forceGlass: true,
                  borderRadius: 26,
                  padding: const EdgeInsets.all(EngrewSpacing.xl),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            colors: [
                              EngrewColors.teal600,
                              EngrewColors.olive500,
                            ],
                          ),
                        ),
                        child: const Icon(
                          Icons.explore_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: EngrewSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Discover Your Level',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Free adaptive CEFR test (A1–C2) • ~20 min',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: EngrewColors.mutedText(theme.brightness),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: EngrewSpacing.md),

                // Frosted Lead Form Card
                LiquidGlassSurface(
                  forceGlass: true,
                  borderRadius: 24,
                  padding: const EdgeInsets.all(EngrewSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Details',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _firstCtrl,
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              decoration: const InputDecoration(
                                labelText: 'First Name',
                                prefixIcon: Icon(
                                  Icons.person_outline_rounded,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: EngrewSpacing.sm),
                          Expanded(
                            child: TextField(
                              controller: _lastCtrl,
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              decoration: const InputDecoration(
                                labelText: 'Last Name',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: EngrewSpacing.sm),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        onTapOutside: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined, size: 18),
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.sm),
                      TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        onTapOutside: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon: Icon(Icons.phone_outlined, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: EngrewSpacing.lg),

                Text(
                  'Choose Your Track',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: EngrewSpacing.sm),

                assessmentsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Text(err.toString()),
                  data: (items) => Column(
                    children: [
                      for (final a in items)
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
                                    color:
                                        (a.targetLanguage.toLowerCase() == 'he'
                                                ? EngrewColors.olive500
                                                : EngrewColors.teal600)
                                            .withValues(alpha: 0.16),
                                  ),
                                  child: Text(
                                    a.targetLanguage.toUpperCase(),
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color:
                                          a.targetLanguage.toLowerCase() == 'he'
                                          ? (isDark
                                                ? EngrewColors.olive300
                                                : EngrewColors.olive700)
                                          : (isDark
                                                ? EngrewColors.teal300
                                                : EngrewColors.teal800),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: EngrewSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        a.localizedTitle(localeCode),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        [
                                          if (a.questionCount > 0)
                                            '${a.questionCount} Qs',
                                          '${a.durationMinutes} min',
                                          'max ${a.maxMistakes} mistakes',
                                        ].join(' · '),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: EngrewColors.mutedText(
                                                theme.brightness,
                                              ),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: EngrewColors.teal800,
                                    foregroundColor: Colors.white,
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: _loading ? null : () => _start(a),
                                  child: const Text('Start'),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionGlassTile extends StatelessWidget {
  const _OptionGlassTile({
    required this.optionKey,
    required this.label,
    required this.isSelected,
    this.isCorrect,
    required this.onTap,
  });

  final String optionKey;
  final String label;
  final bool isSelected;
  final bool? isCorrect;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    Color? borderColor;
    if (isCorrect == true) {
      borderColor = EngrewColors.liveLight;
    } else if (isCorrect == false) {
      borderColor = const Color(0xFFEF4444);
    } else if (isSelected) {
      borderColor = EngrewColors.goldAccent(theme.brightness);
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: borderColor != null
              ? Border.all(color: borderColor, width: 1.8)
              : null,
        ),
        child: LiquidGlassSurface(
          forceGlass: true,
          borderRadius: 19,
          padding: const EdgeInsets.symmetric(
            horizontal: EngrewSpacing.md,
            vertical: EngrewSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: borderColor != null
                      ? borderColor.withValues(alpha: 0.2)
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : EngrewColors.teal900.withValues(alpha: 0.08)),
                ),
                child: Text(
                  optionKey,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: borderColor,
                  ),
                ),
              ),
              const SizedBox(width: EngrewSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isCorrect == true)
                const Icon(
                  Icons.check_circle_rounded,
                  color: EngrewColors.liveLight,
                )
              else if (isCorrect == false)
                const Icon(Icons.cancel_rounded, color: Color(0xFFEF4444)),
            ],
          ),
        ),
      ),
    );
  }
}
