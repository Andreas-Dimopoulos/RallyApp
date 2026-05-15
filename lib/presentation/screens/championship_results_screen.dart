import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/championship_attempt.dart';
import '../../data/models/question.dart';
import '../../data/repositories/user_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import 'briefing_screen.dart';
import 'championship_quiz_screen.dart';

class ChampionshipResultsScreen extends StatelessWidget {
  final List<Question> questions;
  final List<bool> correctness;
  final ChampionshipAttempt attempt;

  const ChampionshipResultsScreen({
    super.key,
    required this.questions,
    required this.correctness,
    required this.attempt,
  });

  // ── helpers ──────────────────────────────────────────────────────

  static const _stageNames = {1: 'Greece', 2: 'United Kingdom', 3: 'France'};
  static const _stageFlags = {1: '🇬🇷', 2: '🇬🇧', 3: '🇫🇷'};

  String _stageMedal(int correct) {
    if (correct >= 5) return '🥇';
    if (correct == 4) return '🥈';
    if (correct == 3) return '🥉';
    return '❌';
  }

  Color _stageMedalColor(int correct) {
    if (correct >= 5) return AppColors.gold;
    if (correct == 4) return AppColors.silver;
    if (correct == 3) return AppColors.bronze;
    return AppColors.dnf;
  }

  List<Question> _wrongQuestions() {
    final out = <Question>[];
    for (int i = 0; i < questions.length; i++) {
      if (i >= correctness.length || !correctness[i]) {
        out.add(questions[i]);
      }
    }
    return out;
  }

  Map<int, int> _scoresByStage() => {
        1: attempt.greeceScore,
        2: attempt.ukScore,
        3: attempt.franceScore,
      };

  // ── navigation ───────────────────────────────────────────────────

  Future<void> _goToBriefing(BuildContext context, int stageId) async {
    final userId = context.read<AuthProvider>().currentUserId;
    final stage = await UserRepository().getStageWithProgress(userId, stageId);
    if (stage == null || !context.mounted) return;
    final gp = context.read<GameProvider>();
    await gp.loadStage(stage);
    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BriefingScreen()),
    );
  }

  void _replay(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => const ChampionshipQuizScreen()),
    );
  }

  // ── build ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final scores = _scoresByStage();
    final wrongQs = _wrongQuestions();
    final weakStages =
        scores.entries.where((e) => e.value < 3).map((e) => e.key).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Championship Results'),
        backgroundColor: AppColors.surfaceCard,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildTotalScore(),
          const SizedBox(height: 20),
          _buildStageBreakdown(scores),
          if (weakStages.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildRecommendationBanner(context, weakStages),
          ],
          if (wrongQs.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildWrongAnswersList(wrongQs),
          ],
          const SizedBox(height: 24),
          _buildReplayButton(context),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTotalScore() {
    final total = attempt.totalScore;
    final outOf = questions.length;
    final pct = outOf > 0 ? total / outOf : 0.0;

    Color scoreColor;
    String trophy;
    if (pct >= 0.9) {
      scoreColor = AppColors.gold;
      trophy = '🏆';
    } else if (pct >= 0.7) {
      scoreColor = AppColors.silver;
      trophy = '🥈';
    } else if (pct >= 0.5) {
      scoreColor = AppColors.bronze;
      trophy = '🥉';
    } else {
      scoreColor = AppColors.dnf;
      trophy = '🏁';
    }

    return Card(
      color: AppColors.surfaceCard,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          children: [
            Text(trophy, style: const TextStyle(fontSize: 52)),
            const SizedBox(height: 12),
            Text(
              '$total / $outOf',
              style: TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.bold,
                color: scoreColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Total Score',
              style: TextStyle(fontSize: 14, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageBreakdown(Map<int, int> scores) {
    return Card(
      color: AppColors.surfaceCard,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stage Breakdown',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent),
            ),
            const SizedBox(height: 12),
            ...scores.entries.map((e) {
              final stageId = e.key;
              final correct = e.value;
              final flag = _stageFlags[stageId] ?? '';
              final name = _stageNames[stageId] ?? '';
              final medal = _stageMedal(correct);
              final color = _stageMedalColor(correct);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(flag,
                        style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.onSurface),
                      ),
                    ),
                    Text(
                      '$correct / 5',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: color),
                    ),
                    const SizedBox(width: 8),
                    Text(medal,
                        style: const TextStyle(fontSize: 18)),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationBanner(
      BuildContext context, List<int> weakStages) {
    return Column(
      children: weakStages.map((stageId) {
        final name = _stageNames[stageId] ?? '';
        final flag = _stageFlags[stageId] ?? '';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.10),
            border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Text(flag, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'We recommend reviewing $name again',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.onSurface),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _goToBriefing(context, stageId),
                child: const Text('Review',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWrongAnswersList(List<Question> wrongQs) {
    return Card(
      color: AppColors.surfaceCard,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cancel_outlined,
                    color: AppColors.wrongFeedback, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Wrong Answers (${wrongQs.length})',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.wrongFeedback),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...wrongQs.asMap().entries.map((entry) {
              final i = entry.key;
              final q = entry.value;
              final flag = _stageFlags[q.stageId] ?? '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (i > 0)
                    const Divider(color: Colors.white12, height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(flag,
                          style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          q.questionText,
                          style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.onSurface,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle,
                          color: AppColors.correctFeedback, size: 15),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          q.correctText,
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.correctFeedback,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    q.explanation,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.white60),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildReplayButton(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.replay),
      label: const Text('Replay Championship Quiz'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: () => _replay(context),
    );
  }
}
