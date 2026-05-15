import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/championship_attempt.dart';
import '../../data/models/stage_model.dart';
import '../../data/repositories/stats_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/stats_provider.dart';

// ── File-level helpers ───────────────────────────────────────────────

Color _stageColor(int id) => switch (id) {
      1 => AppColors.greece,
      2 => AppColors.uk,
      _ => AppColors.france,
    };

String _fmtTime(int s) {
  final m = s ~/ 60;
  final sec = s % 60;
  return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
}

String _fmtStudyTime(int seconds) {
  if (seconds <= 0) return '0s';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final parts = <String>[];
  if (h > 0) parts.add('${h}h');
  if (m > 0) parts.add('${m}m');
  if (s > 0 || parts.isEmpty) parts.add('${s}s');
  return parts.join(' ');
}

String _fmtStudyTimeShort(int seconds) {
  if (seconds <= 0) return '0s';
  if (seconds >= 3600) return '${seconds ~/ 3600}h';
  if (seconds >= 60) return '${seconds ~/ 60}m';
  return '${seconds}s';
}

// ════════════════════════════════════════════════════════════════════
//  StatsScreen
// ════════════════════════════════════════════════════════════════════

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _statsRepo = StatsRepository();

  int _totalBriefingTime = 0;
  Map<int, int> _briefingTimePerStage = {};
  Map<int, int> _briefingVisitsPerStage = {};
  List<ChampionshipAttempt> _champAttempts = [];
  List<MapEntry<String, int>> _champWeakTopics = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatsProvider>().load();
      _loadExtra();
    });
  }

  Future<void> _loadExtra() async {
    final userId = context.read<AuthProvider>().currentUserId;
    final totalTime = await _statsRepo.getTotalBriefingTime(userId);
    final timePerStage = await _statsRepo.getBriefingTimePerStage(userId);
    final visitsPerStage = await _statsRepo.getBriefingVisitsPerStage(userId);
    final champAttempts = await _statsRepo.getChampionshipAttempts(userId);
    final weakTopics = await _statsRepo.getChampionshipWeakTopics(userId);
    if (!mounted) return;
    setState(() {
      _totalBriefingTime = totalTime;
      _briefingTimePerStage = timePerStage;
      _briefingVisitsPerStage = visitsPerStage;
      _champAttempts = champAttempts;
      _champWeakTopics = weakTopics;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: Consumer<StatsProvider>(
        builder: (_, stats, _) {
          if (stats.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          // ── Pre-compute derived values ────────────────────────
          final g = stats.globalStats;
          final stages = stats.stages;
          final stagesCompleted =
              stages.where((s) => s.isCompleted).length;
          final totalAttempts = (g['total_sessions'] as int?) ?? 0;

          // Fastest single completed race across all stages
          int? overallBest;
          for (final row in stats.bestTimesPerStage) {
            final t = row['best_time'] as int?;
            if (t != null) {
              overallBest =
                  overallBest == null ? t : math.min(overallBest, t);
            }
          }

          // Championship medal: worst single-stage medal across all 3 stages
          String champMedal = '—';
          if (stagesCompleted >= 3) {
            const rank = {'gold': 0, 'silver': 1, 'bronze': 2};
            final worstRank = stages
                .map((s) => rank[s.bestMedal] ?? 3)
                .reduce(math.max);
            if (worstRank == 0) {
              champMedal = '🥇';
            } else if (worstRank == 1) {
              champMedal = '🥈';
            } else {
              champMedal = '🥉';
            }
          }

          // Lookup maps for per-stage widgets
          final accMap = <int, Map<String, dynamic>>{
            for (final r in stats.stageAccuracy)
              r['stage_id'] as int: r,
          };
          final bestTimeMap = <int, int>{
            for (final r in stats.bestTimesPerStage)
              r['stage_id'] as int: (r['best_time'] as int?) ?? 0,
          };

          return RefreshIndicator(
            onRefresh: () async {
              await Future.wait([stats.refresh(), _loadExtra()]);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // ── 1. Championship Overview ──────────────────────
                _SectionHeader('Championship'),
                _OverviewCard(
                  stagesCompleted: stagesCompleted,
                  totalAttempts: totalAttempts,
                  overallBestTime:
                      overallBest != null ? _fmtTime(overallBest) : '—',
                  champMedal: champMedal,
                ),
                const SizedBox(height: 24),

                // ── 2. Per-Stage Breakdown ─────────────────────────
                _SectionHeader('Stage Breakdown'),
                for (final stage in stages)
                  _StageCard(
                    stage: stage,
                    accuracy: accMap[stage.id],
                    bestTime: bestTimeMap[stage.id],
                  ),
                const SizedBox(height: 24),

                // ── 3. Study Time ──────────────────────────────────
                _SectionHeader('📖 Study Time'),
                _BriefingTimeSection(
                  totalSeconds: _totalBriefingTime,
                  timePerStage: _briefingTimePerStage,
                  visitsPerStage: _briefingVisitsPerStage,
                ),
                const SizedBox(height: 24),

                // ── 4. Weak Topics Bar Chart ───────────────────────
                _SectionHeader('Your Trouble Spots'),
                _TopicsBarChart(data: stats.topicWrongCounts),
                const SizedBox(height: 24),

                // ── 5. Performance Over Time Line Chart ────────────
                _SectionHeader('Race Times'),
                _TimeSeriesChart(
                  data: stats.sessionTimeSeries,
                  stages: stages,
                ),
                const SizedBox(height: 24),

                // ── 6. Wrong Answers Pie Chart ─────────────────────
                _SectionHeader('Wrong Answers by Stage'),
                _WrongsPieChart(
                  data: stats.wrongAnswersPerStage,
                  stages: stages,
                ),
                const SizedBox(height: 24),

                // ── 7. Championship Quiz Stats ─────────────────────
                _SectionHeader('🏆 Championship Quiz'),
                _ChampionshipQuizSection(
                  attempts: _champAttempts,
                  weakTopics: _champWeakTopics,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Shared small widgets
// ════════════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall!.copyWith(
                color: AppColors.accent,
                fontSize: 10,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w800,
              ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final String icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) => Container(
        height: 110,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12, color: Colors.white38, height: 1.5),
            ),
          ],
        ),
      );
}

// ════════════════════════════════════════════════════════════════════
//  1. Championship Overview
// ════════════════════════════════════════════════════════════════════

class _OverviewCard extends StatelessWidget {
  final int stagesCompleted;
  final int totalAttempts;
  final String overallBestTime;
  final String champMedal;

  const _OverviewCard({
    required this.stagesCompleted,
    required this.totalAttempts,
    required this.overallBestTime,
    required this.champMedal,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(children: [
              _StatTile(
                icon: Icons.flag_outlined,
                label: 'Stages',
                value: '$stagesCompleted / 3',
                color: stagesCompleted == 3
                    ? AppColors.gold
                    : AppColors.onSurface,
              ),
              const SizedBox(width: 8),
              _StatTile(
                icon: Icons.refresh,
                label: 'Attempts',
                value: '$totalAttempts',
                color: AppColors.onSurface,
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              _StatTile(
                icon: Icons.timer_outlined,
                label: 'Best Race',
                value: overallBestTime,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              _StatTile(
                icon: Icons.emoji_events_outlined,
                label: 'Championship',
                value: champMedal,
                isEmoji: true,
                color: AppColors.gold,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isEmoji;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.isEmoji = false,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface.withAlpha(160),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(height: 4),
              Text(
                value,
                style: isEmoji
                    ? const TextStyle(fontSize: 26)
                    : TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: Colors.white54),
              ),
            ],
          ),
        ),
      );
}

// ════════════════════════════════════════════════════════════════════
//  2. Per-Stage Card
// ════════════════════════════════════════════════════════════════════

class _StageCard extends StatelessWidget {
  final StageModel stage;
  final Map<String, dynamic>? accuracy;
  final int? bestTime;

  const _StageCard({
    required this.stage,
    required this.accuracy,
    required this.bestTime,
  });

  String _medalEmoji() {
    if (!stage.isUnlocked) return '🔒';
    return switch (stage.bestResult) {
      'Gold'   => '🥇',
      'Silver' => '🥈',
      'Bronze' => '🥉',
      'DNF'    => '💥',
      _        => '—',
    };
  }

  @override
  Widget build(BuildContext context) {
    final sc = _stageColor(stage.id);
    final totalAnswers = (accuracy?['total_answers'] as int?) ?? 0;
    final accuracyVal = (accuracy?['accuracy'] as num?)?.toDouble() ?? 0.0;
    final notAttempted =
        stage.isUnlocked && stage.completionCount == 0;

    return Card(
      color: AppColors.surfaceCard,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          // ── Card header ──────────────────────────────────────
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: sc.withAlpha(35),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(left: BorderSide(color: sc, width: 3)),
            ),
            child: Row(
              children: [
                Text(stage.flagEmoji,
                    style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stage.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(stage.country,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white54)),
                    ],
                  ),
                ),
                Text(_medalEmoji(),
                    style: const TextStyle(fontSize: 28)),
              ],
            ),
          ),

          // ── Card body ────────────────────────────────────────
          if (!stage.isUnlocked)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '🔒  Complete the previous stage to unlock.',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            )
          else if (notAttempted)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Not attempted yet — ready to race?',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                children: [
                  // Stat chips
                  Row(children: [
                    _InfoChip(
                      label: bestTime != null ? _fmtTime(bestTime!) : '—',
                      sublabel: 'Best time',
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 6),
                    _InfoChip(
                      label: '${stage.completionCount}',
                      sublabel: 'Attempts',
                      color: AppColors.onSurface,
                    ),
                    const SizedBox(width: 6),
                    _InfoChip(
                      label:
                          '${(accuracyVal * 100).toStringAsFixed(0)}%',
                      sublabel: 'Accuracy',
                      color: accuracyVal >= 0.7
                          ? AppColors.correctFeedback
                          : accuracyVal >= 0.4
                              ? AppColors.accent
                              : AppColors.wrongFeedback,
                    ),
                  ]),
                  const SizedBox(height: 10),
                  // Accuracy bar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Answer accuracy',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.white54)),
                          Text('$totalAnswers answers',
                              style: const TextStyle(
                                  fontSize: 10, color: Colors.white38)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: accuracyVal.clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation(
                            accuracyVal >= 0.7
                                ? AppColors.correctFeedback
                                : accuracyVal >= 0.4
                                    ? AppColors.accent
                                    : AppColors.wrongFeedback,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String sublabel;
  final Color color;

  const _InfoChip({
    required this.label,
    required this.sublabel,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding:
              const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(sublabel,
                  style: const TextStyle(
                      fontSize: 9, color: Colors.white38)),
            ],
          ),
        ),
      );
}

// ════════════════════════════════════════════════════════════════════
//  3. Study Time
// ════════════════════════════════════════════════════════════════════

class _BriefingTimeSection extends StatelessWidget {
  final int totalSeconds;
  final Map<int, int> timePerStage;
  final Map<int, int> visitsPerStage;

  const _BriefingTimeSection({
    required this.totalSeconds,
    required this.timePerStage,
    required this.visitsPerStage,
  });

  @override
  Widget build(BuildContext context) {
    if (timePerStage.isEmpty) {
      return const _EmptyState(
        icon: '📖',
        message:
            'No study sessions yet.\nReview the briefing before your next race!',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Total time headline
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.menu_book,
                  color: AppColors.accent, size: 20),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _fmtStudyTime(totalSeconds),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                  const Text(
                    'Total study time',
                    style:
                        TextStyle(fontSize: 10, color: Colors.white54),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Time spent studying per stage',
          style: TextStyle(fontSize: 10, color: Colors.white38),
        ),
        const SizedBox(height: 6),
        _BriefingTimeChart(
          timePerStage: timePerStage,
          visitsPerStage: visitsPerStage,
        ),
      ],
    );
  }
}

class _BriefingTimeChart extends StatelessWidget {
  final Map<int, int> timePerStage;
  final Map<int, int> visitsPerStage;

  const _BriefingTimeChart({
    required this.timePerStage,
    required this.visitsPerStage,
  });

  @override
  Widget build(BuildContext context) {
    const stageIds = [1, 2, 3];
    const flags = {1: '🇬🇷', 2: '🇬🇧', 3: '🇫🇷'};

    final maxSecs = stageIds
        .map((id) => (timePerStage[id] ?? 0).toDouble())
        .reduce(math.max);

    if (maxSecs == 0) {
      return const _EmptyState(
        icon: '📖',
        message: 'No study sessions recorded yet.',
      );
    }

    final groups = stageIds.asMap().entries.map((e) {
      final stageId = e.value;
      final secs = (timePerStage[stageId] ?? 0).toDouble();
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: secs,
            color: _stageColor(stageId),
            width: 36,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    }).toList();

    return Container(
      height: 200,
      padding: const EdgeInsets.only(top: 8, right: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: BarChart(
        BarChartData(
          maxY: maxSecs * 1.3,
          barGroups: groups,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: Colors.white10, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval:
                    math.max(1, (maxSecs / 4).ceilToDouble()),
                getTitlesWidget: (v, _) => Text(
                  _fmtStudyTimeShort(v.toInt()),
                  style: const TextStyle(
                      fontSize: 8, color: Colors.white38),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= stageIds.length) {
                    return const SizedBox();
                  }
                  final stageId = stageIds[i];
                  final visits = visitsPerStage[stageId] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(flags[stageId] ?? '',
                            style: const TextStyle(fontSize: 16)),
                        Text(
                          '${visits}x',
                          style: const TextStyle(
                              fontSize: 9, color: Colors.white38),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  4. Weak Topics Bar Chart
// ════════════════════════════════════════════════════════════════════

class _TopicsBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _TopicsBarChart({required this.data});

  // 4-letter abbreviation of first word
  String _abbr(String tag) {
    final w = tag.split('_').first;
    if (w.isEmpty) return '?';
    final cap = '${w[0].toUpperCase()}${w.substring(1)}';
    return cap.length <= 5 ? cap : '${cap.substring(0, 4)}…';
  }

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const _EmptyState(
        icon: '🎉',
        message: 'No trouble spots yet!\nKeep up the clean driving.',
      );
    }

    final maxCount = data
        .map((m) => (m['wrong_count'] as int?) ?? 0)
        .reduce(math.max)
        .toDouble();

    final groups = data.asMap().entries.map((e) {
      final count = ((e.value['wrong_count'] as int?) ?? 0).toDouble();
      final ratio = maxCount > 0 ? count / maxCount : 0.0;
      final barColor = ratio > 0.66
          ? AppColors.wrongFeedback
          : ratio > 0.33
              ? AppColors.accent
              : AppColors.correctFeedback;
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: count,
            color: barColor,
            width: 22,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(5)),
          ),
        ],
      );
    }).toList();

    return Container(
      height: 200,
      padding: const EdgeInsets.only(top: 8, right: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: BarChart(
        BarChartData(
          maxY: maxCount * 1.25,
          barGroups: groups,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: Colors.white10, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: math.max(1, (maxCount / 4).ceilToDouble()),
                getTitlesWidget: (v, _) => Text(
                  '${v.toInt()}',
                  style: const TextStyle(
                      fontSize: 9, color: Colors.white38),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= data.length) return const SizedBox();
                  final tag =
                      data[i]['topic_tag'] as String? ?? '';
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _abbr(tag),
                      style: const TextStyle(
                          fontSize: 9, color: Colors.white54),
                    ),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  5. Performance Over Time Line Chart
// ════════════════════════════════════════════════════════════════════

class _TimeSeriesChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final List<StageModel> stages;

  const _TimeSeriesChart({required this.data, required this.stages});

  @override
  Widget build(BuildContext context) {
    // Group sessions by stage_id (data already ordered by stage_id, started_at)
    final grouped = <int, List<double>>{};
    for (final row in data) {
      final stageId = row['stage_id'] as int;
      final t = (row['total_time_seconds'] as int?)?.toDouble() ?? 0.0;
      grouped.putIfAbsent(stageId, () => []).add(t);
    }
    // Only stages with ≥2 sessions show a trend
    grouped.removeWhere((_, times) => times.length < 2);

    if (grouped.isEmpty) {
      return const _EmptyState(
        icon: '📈',
        message:
            'Complete each stage at least twice\nto see improvement trends.',
      );
    }

    final lines = grouped.entries.map((e) {
      final color = _stageColor(e.key);
      final spots = e.value
          .asMap()
          .entries
          .map((s) => FlSpot(s.key.toDouble() + 1, s.value))
          .toList();
      return LineChartBarData(
        spots: spots,
        isCurved: true,
        color: color,
        barWidth: 2.5,
        isStrokeCapRound: true,
        dotData: FlDotData(
          show: true,
          getDotPainter: (spot, pct, bar, idx) => FlDotCirclePainter(
            radius: 3,
            color: bar.color ?? AppColors.primary,
            strokeWidth: 0,
            strokeColor: Colors.transparent,
          ),
        ),
        belowBarData: BarAreaData(
          show: true,
          color: color.withAlpha(18),
        ),
      );
    }).toList();

    final allTimes =
        grouped.values.expand((l) => l).toList();
    final minY = allTimes.reduce(math.min);
    final maxY = allTimes.reduce(math.max);
    final maxX = grouped.values
        .map((l) => l.length)
        .reduce(math.max)
        .toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Legend
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: grouped.keys.map((id) {
            final stage = stages.firstWhere((s) => s.id == id,
                orElse: () => stages.first);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                    width: 14, height: 3, color: _stageColor(id)),
                const SizedBox(width: 5),
                Text(stage.flagEmoji,
                    style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 3),
                Text(stage.country,
                    style: const TextStyle(
                        fontSize: 10, color: Colors.white54)),
              ],
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Container(
          height: 200,
          padding: const EdgeInsets.only(top: 8, right: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: LineChart(
            LineChartData(
              lineBarsData: lines,
              minX: 1,
              maxX: maxX,
              minY: (minY * 0.85).floorToDouble(),
              maxY: (maxY * 1.15).ceilToDouble(),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => const FlLine(
                    color: Colors.white10, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: 30,
                    getTitlesWidget: (v, _) => Text(
                      _fmtTime(v.toInt()),
                      style: const TextStyle(
                          fontSize: 8, color: Colors.white38),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    getTitlesWidget: (v, _) {
                      if (v != v.roundToDouble()) {
                        return const SizedBox();
                      }
                      return Text(
                        '#${v.toInt()}',
                        style: const TextStyle(
                            fontSize: 9, color: Colors.white38),
                      );
                    },
                  ),
                ),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  6. Wrong Answers Pie Chart
// ════════════════════════════════════════════════════════════════════

class _WrongsPieChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final List<StageModel> stages;

  const _WrongsPieChart({required this.data, required this.stages});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const _EmptyState(
        icon: '✅',
        message: 'No wrong answers yet!\nPerfect driving!',
      );
    }

    final total = data
        .map((m) => (m['wrong_count'] as int?) ?? 0)
        .fold(0, (a, b) => a + b);

    final sections = data.map((row) {
      final stageId = row['stage_id'] as int;
      final count = (row['wrong_count'] as int?) ?? 0;
      final pct = total > 0 ? count / total * 100 : 0.0;
      final stage = stages.firstWhere((s) => s.id == stageId,
          orElse: () => stages.first);
      return PieChartSectionData(
        value: count.toDouble(),
        color: _stageColor(stageId),
        title: pct >= 8
            ? '${stage.flagEmoji}\n${pct.toStringAsFixed(0)}%'
            : '',
        radius: 78,
        titleStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          height: 1.5,
        ),
      );
    }).toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Pie
        Expanded(
          flex: 3,
          child: SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: sections,
                sectionsSpace: 3,
                centerSpaceRadius: 30,
                pieTouchData: PieTouchData(enabled: false),
              ),
            ),
          ),
        ),
        // Legend
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...data.map((row) {
                  final stageId = row['stage_id'] as int;
                  final count = (row['wrong_count'] as int?) ?? 0;
                  final pct =
                      total > 0 ? count / total * 100 : 0.0;
                  final stage = stages.firstWhere(
                      (s) => s.id == stageId,
                      orElse: () => stages.first);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _stageColor(stageId),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(stage.flagEmoji,
                            style: const TextStyle(fontSize: 13)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(stage.country,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white70)),
                              Text(
                                '$count wrong  (${pct.toStringAsFixed(0)}%)',
                                style: const TextStyle(
                                    fontSize: 9,
                                    color: Colors.white38),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
                Text(
                  'Total: $total',
                  style: const TextStyle(
                      fontSize: 10,
                      color: Colors.white38,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  7. Championship Quiz Stats
// ════════════════════════════════════════════════════════════════════

class _ChampionshipQuizSection extends StatelessWidget {
  final List<ChampionshipAttempt> attempts;
  final List<MapEntry<String, int>> weakTopics;

  const _ChampionshipQuizSection({
    required this.attempts,
    required this.weakTopics,
  });

  @override
  Widget build(BuildContext context) {
    if (attempts.isEmpty) {
      return const _EmptyState(
        icon: '🏆',
        message:
            'Complete all 3 stages to unlock\nthe Championship Quiz',
      );
    }

    final best =
        attempts.map((a) => a.totalScore).reduce(math.max);
    final avg = attempts.map((a) => a.totalScore).reduce((a, b) => a + b) /
        attempts.length;
    final bestGreece =
        attempts.map((a) => a.greeceScore).reduce(math.max);
    final bestUk =
        attempts.map((a) => a.ukScore).reduce(math.max);
    final bestFrance =
        attempts.map((a) => a.franceScore).reduce(math.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChampOverviewCard(
          best: best,
          totalAttempts: attempts.length,
          average: avg,
        ),
        if (attempts.length >= 2) ...[
          const SizedBox(height: 10),
          const Text(
            'Score over attempts',
            style: TextStyle(fontSize: 10, color: Colors.white38),
          ),
          const SizedBox(height: 6),
          _ChampScoreChart(attempts: attempts),
        ],
        const SizedBox(height: 12),
        _ChampStageRow(
          bestGreece: bestGreece,
          bestUk: bestUk,
          bestFrance: bestFrance,
        ),
        if (weakTopics.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ChampWeakTopics(topics: weakTopics),
        ],
      ],
    );
  }
}

// ─── Overview card ────────────────────────────────────────────────

class _ChampOverviewCard extends StatelessWidget {
  final int best;
  final int totalAttempts;
  final double average;

  const _ChampOverviewCard({
    required this.best,
    required this.totalAttempts,
    required this.average,
  });

  Color _scoreColor(int score) {
    if (score >= 12) return AppColors.gold;
    if (score >= 9) return AppColors.silver;
    if (score >= 6) return AppColors.bronze;
    return AppColors.dnf;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceCard,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          _StatTile(
            icon: Icons.emoji_events,
            label: 'Best',
            value: '$best / 15',
            color: _scoreColor(best),
          ),
          const SizedBox(width: 8),
          _StatTile(
            icon: Icons.refresh,
            label: 'Attempts',
            value: '$totalAttempts',
            color: AppColors.onSurface,
          ),
          const SizedBox(width: 8),
          _StatTile(
            icon: Icons.show_chart,
            label: 'Average',
            value: average.toStringAsFixed(1),
            color: AppColors.accent,
          ),
        ]),
      ),
    );
  }
}

// ─── Score line chart ─────────────────────────────────────────────

class _ChampScoreChart extends StatelessWidget {
  final List<ChampionshipAttempt> attempts;
  const _ChampScoreChart({required this.attempts});

  @override
  Widget build(BuildContext context) {
    final spots = attempts
        .asMap()
        .entries
        .map((e) =>
            FlSpot(e.key.toDouble() + 1, e.value.totalScore.toDouble()))
        .toList();

    return Container(
      height: 180,
      padding: const EdgeInsets.only(top: 8, right: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: attempts.length > 2,
              color: AppColors.accent,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, pct, bar, idx) =>
                    FlDotCirclePainter(
                  radius: 3.5,
                  color: AppColors.accent,
                  strokeWidth: 0,
                  strokeColor: Colors.transparent,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.accent.withAlpha(20),
              ),
            ),
          ],
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(
                y: 12,
                color: AppColors.gold.withAlpha(160),
                strokeWidth: 1.5,
                dashArray: [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  labelResolver: (_) => 'Gold  ',
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          minX: 1,
          maxX: attempts.length.toDouble(),
          minY: 0,
          maxY: 15,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: Colors.white10, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 5,
                getTitlesWidget: (v, _) => Text(
                  '${v.toInt()}',
                  style: const TextStyle(
                      fontSize: 9, color: Colors.white38),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (v, _) {
                  if (v != v.roundToDouble()) return const SizedBox();
                  return Text(
                    '#${v.toInt()}',
                    style: const TextStyle(
                        fontSize: 9, color: Colors.white38),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }
}

// ─── Per-stage best row ───────────────────────────────────────────

class _ChampStageRow extends StatelessWidget {
  final int bestGreece;
  final int bestUk;
  final int bestFrance;

  const _ChampStageRow({
    required this.bestGreece,
    required this.bestUk,
    required this.bestFrance,
  });

  Widget _cell(String flag, int best) {
    final medal = best >= 5
        ? '🥇'
        : best == 4
            ? '🥈'
            : best == 3
                ? '🥉'
                : '';
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface.withAlpha(160),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(flag, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(
              '$best / 5${medal.isNotEmpty ? '  $medal' : ''}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.accent,
              ),
            ),
            const Text(
              'Best',
              style: TextStyle(fontSize: 9, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _cell('🇬🇷', bestGreece),
        const SizedBox(width: 8),
        _cell('🇬🇧', bestUk),
        const SizedBox(width: 8),
        _cell('🇫🇷', bestFrance),
      ],
    );
  }
}

// ─── Weak topics chips ────────────────────────────────────────────

class _ChampWeakTopics extends StatelessWidget {
  final List<MapEntry<String, int>> topics;
  const _ChampWeakTopics({required this.topics});

  String _formatTag(String tag) => tag
      .split('_')
      .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  Color _chipColor(int count) {
    if (count >= 5) return AppColors.wrongFeedback;
    if (count >= 3) return AppColors.accent;
    return AppColors.correctFeedback;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Most missed topics',
          style: TextStyle(fontSize: 10, color: Colors.white54),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: topics.map((e) {
            final color = _chipColor(e.value);
            return Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withAlpha(120)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatTag(e.key)}: missed ${e.value} '
                    'time${e.value == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
