import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../data/student_extras_repository.dart';

/// Full-parity **Liquid Glass** Student Progress & Analytics Screen
/// (`GET /api/v1/students/:id/progress`) matching `StudentProgressTab.tsx`:
/// - 4 KPI summary tiles (Attendance Rate, Study Hours, XP & Streak, Level)
/// - 8-Week Attendance Trend bar chart
/// - 8-Week XP Earned bar chart
/// - Game Accuracy by Type breakdown
/// - 6-Step CEFR Level Progression Roadmap
class StudentProgressScreen extends ConsumerWidget {
  const StudentProgressScreen({super.key});

  String _gameTypeLabel(String type) => switch (type.toUpperCase()) {
    'FLASHCARD' => 'Flashcards',
    'QUIZ' => 'Grammar Quiz',
    'MATCHING' => 'Word Matching',
    'SENTENCE_BUILDER' => 'Sentence Builder',
    'WORD_SCRAMBLE' => 'Word Scramble',
    'SPEED_ROUND' => 'Speed Round',
    'PRONUNCIATION' => 'Pronunciation',
    _ => type,
  };

  Color _gameTypeColor(String type) => switch (type.toUpperCase()) {
    'FLASHCARD' => const Color(0xFF06B6D4),
    'QUIZ' => const Color(0xFFA855F7),
    'MATCHING' => const Color(0xFF10B981),
    'SENTENCE_BUILDER' => const Color(0xFF6366F1),
    'WORD_SCRAMBLE' => const Color(0xFFF59E0B),
    'SPEED_ROUND' => const Color(0xFFF43F5E),
    _ => EngrewColors.teal400,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider).languageCode;
    final async = ref.watch(studentProgressProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Progress & Analytics'),
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(studentProgressProvider);
              await ref.read(studentProgressProvider.future);
            },
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ListView(
                padding: const EdgeInsets.all(EngrewSpacing.xl),
                children: [
                  Text(err.toString(), style: theme.textTheme.bodyMedium),
                ],
              ),
              data: (p) => ListView(
                padding: const EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  EngrewSpacing.sm,
                  EngrewSpacing.lg,
                  64,
                ),
                children: [
                  // Hero Level Mastery Card
                  LiquidGlassSurface(
                    forceGlass: true,
                    borderRadius: 28,
                    padding: const EdgeInsets.all(EngrewSpacing.xl),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 92,
                          height: 92,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 92,
                                height: 92,
                                child: CircularProgressIndicator(
                                  value: (p.masteryPercent / 100).clamp(
                                    0.0,
                                    1.0,
                                  ),
                                  strokeWidth: 8,
                                  backgroundColor: isDark
                                      ? Colors.white.withValues(alpha: 0.12)
                                      : EngrewColors.teal900.withValues(
                                          alpha: 0.12,
                                        ),
                                  valueColor: const AlwaysStoppedAnimation(
                                    Color(0xFFD4AF37),
                                  ),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${p.masteryPercent.round()}%',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: EngrewColors.goldText(
                                        theme.brightness,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Mastery',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: EngrewSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.localizedLevelLabel(localeCode),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                p.pointsToNextLevel > 0
                                    ? '${p.pointsToNextLevel} XP to ${p.nextLevelLabel}'
                                    : 'Max level achieved!',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: EngrewColors.goldText(
                                    theme.brightness,
                                  ),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${p.totalXp} XP · ${p.completedHomework} homework submitted',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: EngrewColors.mutedText(
                                    theme.brightness,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: EngrewSpacing.md),

                  // 2x2 KPI Summary Cards
                  Row(
                    children: [
                      Expanded(
                        child: _ProgressKpi(
                          label: 'Attendance Rate',
                          value: '${p.attendanceRate.round()}%',
                          subtitle: '${p.totalLessonsCompleted} completed',
                          icon: Icons.check_circle_outline_rounded,
                          color: EngrewColors.teal400,
                        ),
                      ),
                      const SizedBox(width: EngrewSpacing.sm),
                      Expanded(
                        child: _ProgressKpi(
                          label: 'Total Study Time',
                          value: '${p.totalStudyHours}h',
                          subtitle:
                              '${p.totalLessonsCompleted}/${p.totalLessons} lessons',
                          icon: Icons.schedule_rounded,
                          color: const Color(0xFF06B6D4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _ProgressKpi(
                          label: 'XP & Streak',
                          value: '${p.totalXp}',
                          subtitle: '${p.currentStreakDays}d streak',
                          icon: Icons.local_fire_department_rounded,
                          color: EngrewColors.olive400,
                        ),
                      ),
                      const SizedBox(width: EngrewSpacing.sm),
                      Expanded(
                        child: _ProgressKpi(
                          label: 'Games Played',
                          value: '${p.gamesPlayed}',
                          subtitle: '${p.averageScore.round()}% avg accuracy',
                          icon: Icons.sports_esports_rounded,
                          color: const Color(0xFFD4AF37),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.lg),

                  // 8-Week Attendance Trend Chart
                  if (p.weeklyAttendance.isNotEmpty) ...[
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(EngrewSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Weekly Attendance Trend',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${p.attendanceRate.round()}% avg',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: EngrewColors.teal400,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          _MiniWeeklyBarChart(
                            labels: p.weeklyAttendance
                                .map((w) => w.weekLabel)
                                .toList(),
                            values: p.weeklyAttendance
                                .map((w) => w.attendanceRate)
                                .toList(),
                            maxValue: 100,
                            unitSuffix: '%',
                            barColor: EngrewColors.teal400,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.md),

                    // 8-Week XP Earned Chart
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(EngrewSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Weekly XP Earned',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${p.totalXp} XP',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: EngrewColors.goldText(
                                    theme.brightness,
                                  ),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          _MiniWeeklyBarChart(
                            labels: p.weeklyAttendance
                                .map((w) => w.weekLabel)
                                .toList(),
                            values: p.weeklyAttendance
                                .map((w) => w.points.toDouble())
                                .toList(),
                            maxValue: p.weeklyAttendance
                                .map((w) => w.points.toDouble())
                                .fold<double>(50, (m, v) => v > m ? v : m),
                            unitSuffix: '',
                            barColor: const Color(0xFFF59E0B),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.lg),
                  ],

                  // Game Accuracy Breakdown by Type
                  if (p.gameAccuracy.isNotEmpty) ...[
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(EngrewSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Game Accuracy by Type',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          for (final g in p.gameAccuracy) ...[
                            _MetricBar(
                              label:
                                  '${_gameTypeLabel(g.type)} (${g.gamesPlayed} rounds)',
                              percent: g.accuracyRate,
                              color: _gameTypeColor(g.type),
                            ),
                            const SizedBox(height: EngrewSpacing.md),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.lg),
                  ],

                  // Level Progression Roadmap
                  if (p.milestones.isNotEmpty)
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(EngrewSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Level Progression Roadmap',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: p.milestones.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 10,
                                  crossAxisSpacing: 10,
                                  childAspectRatio: 2.1,
                                ),
                            itemBuilder: (_, idx) {
                              final m = p.milestones[idx];
                              final passed = m.isCompleted && !m.isCurrent;
                              final accent = m.isCurrent
                                  ? const Color(0xFFA855F7)
                                  : passed
                                  ? EngrewColors.liveLight
                                  : EngrewColors.mutedText(theme.brightness);
                              return Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: accent.withValues(alpha: 0.12),
                                  border: Border.all(
                                    color: accent.withValues(
                                      alpha: m.isCurrent ? 0.8 : 0.35,
                                    ),
                                    width: m.isCurrent ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          passed
                                              ? Icons.check_circle_rounded
                                              : m.isCurrent
                                              ? Icons.star_rounded
                                              : Icons.lock_outline_rounded,
                                          size: 16,
                                          color: accent,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            m.localizedLabel(localeCode),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      passed
                                          ? 'Passed'
                                          : m.isCurrent
                                          ? 'Current Level'
                                          : '${m.targetPoints} XP target',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: accent,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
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

class _MiniWeeklyBarChart extends StatelessWidget {
  const _MiniWeeklyBarChart({
    required this.labels,
    required this.values,
    required this.maxValue,
    required this.unitSuffix,
    required this.barColor,
  });

  final List<String> labels;
  final List<double> values;
  final double maxValue;
  final String unitSuffix;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;

    return SizedBox(
      height: 132,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${values[i].round()}$unitSuffix',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: (values[i] / safeMax).clamp(0.06, 1.0),
                          widthFactor: 0.72,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  barColor,
                                  barColor.withValues(alpha: 0.45),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[i].split(' ').last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                        color: isDark ? Colors.white60 : EngrewColors.slate600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgressKpi extends StatelessWidget {
  const _ProgressKpi({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      forceGlass: true,
      borderRadius: 22,
      padding: const EdgeInsets.all(EngrewSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: EngrewColors.mutedText(theme.brightness),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clamped = percent.clamp(0.0, 100.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${clamped.round()}%',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(EngrewRadii.pill),
          child: LinearProgressIndicator(
            value: clamped / 100,
            minHeight: 8,
            backgroundColor: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : EngrewColors.teal900.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
