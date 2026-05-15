class PlayerAnswer {
  final int? id;
  final int? sessionId; // null during race — set when session is finalised
  final int userId;
  final int questionId;
  final String? chosenOption; // null = timeout
  final bool isCorrect;
  final double? timeTakenSeconds;
  final bool hintUsed;

  const PlayerAnswer({
    this.id,
    this.sessionId,
    required this.userId,
    required this.questionId,
    this.chosenOption,
    required this.isCorrect,
    this.timeTakenSeconds,
    this.hintUsed = false,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'session_id': sessionId,
        'user_id': userId,
        'question_id': questionId,
        'chosen_option': chosenOption,
        'is_correct': isCorrect ? 1 : 0,
        'time_taken_seconds': timeTakenSeconds?.round(),
        'hint_used': hintUsed ? 1 : 0,
      };

  factory PlayerAnswer.fromMap(Map<String, dynamic> m) => PlayerAnswer(
        id: m['id'] as int?,
        sessionId: m['session_id'] as int?,
        userId: m['user_id'] as int,
        questionId: m['question_id'] as int,
        chosenOption: m['chosen_option'] as String?,
        isCorrect: (m['is_correct'] as int) == 1,
        timeTakenSeconds: (m['time_taken_seconds'] as num?)?.toDouble(),
        hintUsed: (m['hint_used'] as int) == 1,
      );

  PlayerAnswer withSession(int sid) => PlayerAnswer(
        id: id,
        sessionId: sid,
        userId: userId,
        questionId: questionId,
        chosenOption: chosenOption,
        isCorrect: isCorrect,
        timeTakenSeconds: timeTakenSeconds,
        hintUsed: hintUsed,
      );
}
