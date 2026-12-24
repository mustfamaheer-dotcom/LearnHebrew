import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../data/student_extras_repository.dart';

/// Student Progress & Analytics Screen (`GET /api/v1/students/:id/progress`).
class StudentProgressScreen extends ConsumerWidget {
  const StudentProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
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
            onRefresh: () async => ref.invalidate(studentProgressProvider),
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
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
                                  backgroundColor: Colors.white.withValues(
                                    alpha: isDark ? 0.1 : 0.4,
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
                                    p.levelCode,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFFF6DE96),
                                    ),
                                  ),
                                  Text(
                                    '${p.masteryPercent.round()}%',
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
                                'Current Mastery',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${p.totalXp} XP earned across ${p.totalLessonsCompleted} completed lessons.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? Colors.white70
                                      : EngrewColors.slate600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: EngrewSpacing.md),

                  // 2x2 KPI Grid
                  Row(
                    children: [
                      Expanded(
                        child: _ProgressKpi(
                          label: 'Completed Lessons',
                          value: '${p.totalLessonsCompleted}',
                          icon: Icons.school_rounded,
                          color: EngrewColors.teal400,
                        ),
                      ),
                      const SizedBox(width: EngrewSpacing.sm),
                      Expanded(
                        child: _ProgressKpi(
                          label: 'Current Streak',
                          value: '${p.currentStreakDays}d',
                          icon: Icons.local_fire_department_rounded,
                          color: EngrewColors.olive400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _ProgressKpi(
                          label: 'Games Played',
                          value: '${p.gamesPlayed}',
                          icon: Icons.sports_esports_rounded,
                          color: const Color(0xFFF6DE96),
                        ),
                      ),
                      const SizedBox(width: EngrewSpacing.sm),
                      Expanded(
                        child: _ProgressKpi(
                          label: 'Avg Game Score',
                          value: '${p.averageScore.round()}%',
                          icon: Icons.trending_up_rounded,
                          color: EngrewColors.liveLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: EngrewSpacing.lg),

                  // Detailed Breakdown Bars
                  LiquidGlassSurface(
                    forceGlass: true,
                    borderRadius: 24,
                    padding: const EdgeInsets.all(EngrewSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Performance Breakdown',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),
                        _MetricBar(
                          label: 'Attendance Rate',
                          percent: p.attendanceRate,
                          color: EngrewColors.teal400,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        _MetricBar(
                          label: 'Homework Completion',
                          percent: p.homeworkCompletionRate,
                          color: EngrewColors.olive400,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        _MetricBar(
                          label: 'Level Mastery',
                          percent: p.masteryPercent,
                          color: const Color(0xFFD4AF37),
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

class _ProgressKpi extends StatelessWidget {
  const _ProgressKpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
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
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.labelSmall),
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
    final clamped = percent.clamp(0.0, 100.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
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
            backgroundColor: Colors.white.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
