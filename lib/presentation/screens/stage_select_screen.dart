import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/game_constants.dart';
import '../../data/models/stage_model.dart';
import '../providers/stats_provider.dart';
import '../providers/game_provider.dart';
import 'briefing_screen.dart';

class StageSelectScreen extends StatefulWidget {
  const StageSelectScreen({super.key});

  @override
  State<StageSelectScreen> createState() => _StageSelectScreenState();
}

class _StageSelectScreenState extends State<StageSelectScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatsProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Stage')),
      body: Consumer<StatsProvider>(
        builder: (_, stats, _) {
          if (stats.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 16),
            itemCount: stats.stages.length,
            itemBuilder: (_, i) => _StageCard(stage: stats.stages[i]),
          );
        },
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  final StageModel stage;
  const _StageCard({required this.stage});

  Color _medalColor(String? medal) => switch (medal) {
        GameConstants.resultGold   => AppColors.gold,
        GameConstants.resultSilver => AppColors.silver,
        GameConstants.resultBronze => AppColors.bronze,
        _                          => AppColors.dnf,
      };

  @override
  Widget build(BuildContext context) {
    final locked = !stage.isUnlocked;
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: Text(stage.flagEmoji,
            style: TextStyle(
                fontSize: 36, color: locked ? Colors.white24 : null)),
        title: Text(
          stage.name,
          style: TextStyle(
              fontWeight: FontWeight.bold,
              color: locked ? Colors.white38 : AppColors.onSurface),
        ),
        subtitle: Text(
          locked
              ? '🔒 Finish previous stage (Bronze+) to unlock'
              : stage.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 12,
              color: locked ? Colors.white30 : Colors.white60),
        ),
        trailing: stage.bestMedal != null
            ? Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _medalColor(stage.bestMedal),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  stage.bestResult,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold),
                ),
              )
            : locked
                ? const Icon(Icons.lock, color: Colors.white30)
                : const Icon(Icons.chevron_right, color: AppColors.accent),
        onTap: locked
            ? null
            : () async {
                final gp = context.read<GameProvider>();
                await gp.loadStage(stage);
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const BriefingScreen()),
                  );
                }
              },
      ),
    );
  }
}
