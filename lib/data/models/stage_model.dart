import '../../core/constants/game_constants.dart';

class StageModel {
  final int id;
  final String name;
  final String country;
  final String countryCode;
  final String description;
  final String flagEmoji;
  final int backgroundColorValue;
  // Progress fields — populated via JOIN with user_stage_progress
  final bool isUnlocked;
  final String? bestMedal; // null = never completed; 'gold'/'silver'/'bronze'/'dnf'
  final int? bestTimeSeconds;
  final int completionCount;

  const StageModel({
    required this.id,
    required this.name,
    required this.country,
    required this.countryCode,
    required this.description,
    required this.flagEmoji,
    required this.backgroundColorValue,
    required this.isUnlocked,
    this.bestMedal,
    this.bestTimeSeconds,
    this.completionCount = 0,
  });

  String get bestResult {
    if (bestMedal == null) return '—';
    return switch (bestMedal) {
      GameConstants.resultGold   => 'Gold',
      GameConstants.resultSilver => 'Silver',
      GameConstants.resultBronze => 'Bronze',
      _                          => 'DNF',
    };
  }

  bool get isCompleted =>
      bestMedal != null && bestMedal != GameConstants.resultDnf;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'country': country,
        'country_code': countryCode,
        'description': description,
        'flag_emoji': flagEmoji,
        'background_color': backgroundColorValue,
      };

  factory StageModel.fromMap(Map<String, dynamic> m) => StageModel(
        id: m['id'] as int,
        name: m['name'] as String,
        country: m['country'] as String,
        countryCode: m['country_code'] as String,
        description: m['description'] as String,
        flagEmoji: m['flag_emoji'] as String,
        backgroundColorValue: m['background_color'] as int,
        isUnlocked: (m['is_unlocked'] as int? ?? 0) == 1,
        bestMedal: m['best_medal'] as String?,
        bestTimeSeconds: m['best_time_seconds'] as int?,
        completionCount: (m['completion_count'] as int?) ?? 0,
      );

  StageModel copyWith({
    bool? isUnlocked,
    String? bestMedal,
    int? bestTimeSeconds,
    int? completionCount,
  }) =>
      StageModel(
        id: id,
        name: name,
        country: country,
        countryCode: countryCode,
        description: description,
        flagEmoji: flagEmoji,
        backgroundColorValue: backgroundColorValue,
        isUnlocked: isUnlocked ?? this.isUnlocked,
        bestMedal: bestMedal ?? this.bestMedal,
        bestTimeSeconds: bestTimeSeconds ?? this.bestTimeSeconds,
        completionCount: completionCount ?? this.completionCount,
      );
}
