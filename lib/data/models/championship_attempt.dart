class ChampionshipAttempt {
  final int? id;
  final String date;
  final int totalScore;
  final int greeceScore;
  final int ukScore;
  final int franceScore;
  final List<int> wrongQuestionIds;

  const ChampionshipAttempt({
    this.id,
    required this.date,
    required this.totalScore,
    required this.greeceScore,
    required this.ukScore,
    required this.franceScore,
    required this.wrongQuestionIds,
  });

  factory ChampionshipAttempt.fromMap(Map<String, dynamic> m) {
    final raw = m['wrong_question_ids'] as String? ?? '';
    final ids = raw
        .split(',')
        .where((s) => s.isNotEmpty)
        .map(int.parse)
        .toList();
    return ChampionshipAttempt(
      id: m['id'] as int?,
      date: m['date'] as String,
      totalScore: m['total_score'] as int,
      greeceScore: m['greece_score'] as int,
      ukScore: m['uk_score'] as int,
      franceScore: m['france_score'] as int,
      wrongQuestionIds: ids,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'date': date,
      'total_score': totalScore,
      'greece_score': greeceScore,
      'uk_score': ukScore,
      'france_score': franceScore,
      'wrong_question_ids': wrongQuestionIds.join(','),
    };
    if (id != null) map['id'] = id;
    return map;
  }
}
