import 'dart:math';
import '../core/constants/game_constants.dart';
import '../data/models/question.dart';

/// Weighted question selector that adapts the race question pool to the
/// player's historical weak spots.
///
/// Algorithm (per race):
///   1. Group the 15 stage questions by topic_tag.
///   2. Compute a weight for each question:
///        weight = base + topic_weakness_bonus + difficulty_bonus
///   3. Sample [GameConstants.questionsPerRace] questions without replacement
///      using the weights as relative probabilities.
///   4. Shuffle the selected list so question order varies each race.
class AdaptiveLearning {
  static final _rng = Random();

  /// [topicErrorRates] maps topic_tag → error rate in [0, 1].
  /// [playerPassRate] is the fraction of past races the player has passed
  /// (used to tune difficulty). 0.0 = total beginner, 1.0 = expert.
  static List<Question> selectQuestions({
    required List<Question> pool,
    required Map<String, double> topicErrorRates,
    double playerPassRate = 0.5,
    int count = GameConstants.questionsPerRace,
  }) {
    if (pool.length <= count) return List.of(pool)..shuffle(_rng);

    final weights = pool.map((q) {
      // base weight: everyone has a fair chance
      double w = 1.0;

      // Weak-topic bonus: amplify questions from topics the player gets wrong
      final errorRate = topicErrorRates[q.topicTag] ?? 0.0;
      if (errorRate >= GameConstants.weakTopicThreshold) {
        w += 2.0 * errorRate; // up to +2.0 for 100 % error rate
      }

      // Difficulty calibration: when the player is struggling, favour easy
      // questions; when succeeding, favour harder ones.
      if (playerPassRate < 0.4) {
        // struggling – easy questions score higher
        w += (4 - q.difficulty) * 0.5; // easy=+1.5, medium=+1.0, hard=+0.5
      } else if (playerPassRate > 0.7) {
        // excelling – hard questions score higher
        w += (q.difficulty - 1) * 0.5; // easy=0, medium=+0.5, hard=+1.0
      }

      return w;
    }).toList();

    final selected = <Question>[];
    final remaining = List.of(pool);
    final remainingWeights = List.of(weights);

    for (int i = 0; i < count; i++) {
      final totalWeight =
          remainingWeights.fold<double>(0, (a, b) => a + b);
      double pick = _rng.nextDouble() * totalWeight;

      int chosen = 0;
      for (int j = 0; j < remainingWeights.length; j++) {
        pick -= remainingWeights[j];
        if (pick <= 0) {
          chosen = j;
          break;
        }
      }

      selected.add(remaining[chosen]);
      remaining.removeAt(chosen);
      remainingWeights.removeAt(chosen);
    }

    selected.shuffle(_rng);
    return selected;
  }

  /// Derive player pass rate from completed session results.
  /// [results] is a list of result strings ('gold','silver','bronze','dnf').
  static double computePassRate(List<String?> results) {
    if (results.isEmpty) return 0.5; // neutral default for first run
    final passed = results.where((r) => r != null && r != 'dnf').length;
    return passed / results.length;
  }

  /// Returns a recommended difficulty label based on pass rate.
  static String recommendedDifficulty(double passRate) {
    if (passRate < 0.4) return 'Beginner';
    if (passRate < 0.7) return 'Intermediate';
    return 'Advanced';
  }
}
