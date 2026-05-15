class GameConstants {
  // Questions served per race (drawn from pool of 15 per stage)
  static const int questionsPerRace = 10;

  // Wrong-answer thresholds
  static const int maxWrongsBeforeDnf = 3; // 3 wrong = breakdown
  static const int bronzeMaxWrongs = 2;    // 0–2 wrong = pass
  static const int silverMaxWrongs = 1;
  static const int goldMaxWrongs = 0;

  // Stage IDs (match DB seed)
  static const int stageGreece = 1;
  static const int stageUK = 2;
  static const int stageFrance = 3;

  // Result strings stored in DB
  static const String resultGold = 'gold';
  static const String resultSilver = 'silver';
  static const String resultBronze = 'bronze';
  static const String resultDnf = 'dnf';

  // Difficulty levels
  static const int easy = 1;
  static const int medium = 2;
  static const int hard = 3;

  // Time allowed per question (seconds)
  static const int questionTimeLimit = 20;

  // Adaptive learning: error-rate threshold above which a topic is "weak"
  static const double weakTopicThreshold = 0.5;

  // Race animation
  static const double roadSpeedNormal = 1.0;
  static const double roadSpeedPenalty = 0.3;
  static const Duration penaltyDuration = Duration(seconds: 2);
}
