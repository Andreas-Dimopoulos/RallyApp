import 'dart:math';

class Question {
  final int id;
  final int stageId;
  final String questionText;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final String correctOption; // 'A' | 'B' | 'C' | 'D'
  final int difficulty;       // 1=easy, 2=medium, 3=hard
  final String topicTag;
  final String hint;
  final String explanation;
  final int timesShown;
  final int timesWrong;

  const Question({
    required this.id,
    required this.stageId,
    required this.questionText,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.correctOption,
    required this.difficulty,
    required this.topicTag,
    required this.hint,
    required this.explanation,
    this.timesShown = 0,
    this.timesWrong = 0,
  });

  String get correctText => switch (correctOption) {
        'A' => optionA,
        'B' => optionB,
        'C' => optionC,
        _ => optionD,
      };

  double get errorRate =>
      timesShown == 0 ? 0.0 : timesWrong / timesShown;

  List<MapEntry<String, String>> getShuffledOptions() {
    final opts = [
      MapEntry('A', optionA),
      MapEntry('B', optionB),
      MapEntry('C', optionC),
      MapEntry('D', optionD),
    ];
    opts.shuffle(Random());
    return opts;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'stage_id': stageId,
        'question_text': questionText,
        'option_a': optionA,
        'option_b': optionB,
        'option_c': optionC,
        'option_d': optionD,
        'correct_option': correctOption,
        'difficulty': difficulty,
        'topic_tag': topicTag,
        'hint': hint,
        'explanation': explanation,
        'times_shown': timesShown,
        'times_wrong': timesWrong,
      };

  factory Question.fromMap(Map<String, dynamic> m) => Question(
        id: m['id'] as int,
        stageId: m['stage_id'] as int,
        questionText: m['question_text'] as String,
        optionA: m['option_a'] as String,
        optionB: m['option_b'] as String,
        optionC: m['option_c'] as String,
        optionD: m['option_d'] as String,
        correctOption: m['correct_option'] as String,
        difficulty: m['difficulty'] as int,
        topicTag: m['topic_tag'] as String,
        hint: m['hint'] as String,
        explanation: m['explanation'] as String,
        timesShown: (m['times_shown'] as int?) ?? 0,
        timesWrong: (m['times_wrong'] as int?) ?? 0,
      );

  Question copyWith({int? timesShown, int? timesWrong}) => Question(
        id: id,
        stageId: stageId,
        questionText: questionText,
        optionA: optionA,
        optionB: optionB,
        optionC: optionC,
        optionD: optionD,
        correctOption: correctOption,
        difficulty: difficulty,
        topicTag: topicTag,
        hint: hint,
        explanation: explanation,
        timesShown: timesShown ?? this.timesShown,
        timesWrong: timesWrong ?? this.timesWrong,
      );
}
