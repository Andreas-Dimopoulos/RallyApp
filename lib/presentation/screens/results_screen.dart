import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/game_constants.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import 'stage_select_screen.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  String _fmtTime(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  Color _resultColor(String r) => switch (r) {
        GameConstants.resultGold => AppColors.gold,
        GameConstants.resultSilver => AppColors.silver,
        GameConstants.resultBronze => AppColors.bronze,
        _ => AppColors.dnf,
      };

  String _resultEmoji(String r) => switch (r) {
        GameConstants.resultGold => '🥇',
        GameConstants.resultSilver => '🥈',
        GameConstants.resultBronze => '🥉',
        _ => '💥',
      };

  @override
  Widget build(BuildContext context) {
    final gp = context.watch<GameProvider>();
    final result = gp.currentResult;
    final stage = gp.currentStage;
    final passed = result != GameConstants.resultDnf;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Text(_resultEmoji(result),
                  style: const TextStyle(fontSize: 80),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(
                passed ? 'STAGE COMPLETE!' : 'DNF – BREAKDOWN',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                    color: _resultColor(result),
                    fontSize: 24,
                    fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              if (stage != null)
                Text(stage.name,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 32),
              _StatRow(label: 'Race time',   value: _fmtTime(gp.raceDisplaySeconds)),
              _StatRow(label: 'Wrong answers', value: '${gp.wrongAnswers}'),
              _StatRow(label: 'Hints used',    value: '${gp.hintsUsed}'),
              _StatRow(
                label: 'Questions answered',
                value: '${gp.answers.length} / ${gp.totalQuestions}',
              ),
              if (passed)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    result == GameConstants.resultGold
                        ? '🏆 Perfect race! No mistakes!'
                        : 'Next stage unlocked if it wasn\'t before.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.correctFeedback, fontSize: 14),
                  ),
                ),
              if (!passed)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Return to the briefing and try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.wrongFeedback, fontSize: 14),
                  ),
                ),
              const Spacer(),
              ElevatedButton.icon(
                icon: const Icon(Icons.replay),
                label: const Text('RACE AGAIN'),
                onPressed: () async {
                  final s = gp.currentStage!;
                  gp.reset();
                  await gp.loadStage(s);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.list),
                label: const Text('STAGE SELECT'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: Colors.white30),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final userId =
                      context.read<AuthProvider>().currentUserId;
                  await gp.refreshChampionshipStatus(userId);
                  gp.reset();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const StageSelectScreen()),
                      (r) => r.isFirst,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label, value;
  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium!
                  .copyWith(color: Colors.white60)),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge!
                  .copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
