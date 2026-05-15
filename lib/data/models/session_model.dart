class SessionModel {
  final int? id;
  final int userId;
  final int stageId;
  final int attemptNumber;
  final String result; // 'gold' | 'silver' | 'bronze' | 'dnf'
  final int? finalTimeSeconds;
  final String? medal; // null for dnf, else 'gold'|'silver'|'bronze'
  final int timeSpentSeconds;
  final String? completedAt;

  const SessionModel({
    this.id,
    required this.userId,
    required this.stageId,
    required this.attemptNumber,
    required this.result,
    this.finalTimeSeconds,
    this.medal,
    this.timeSpentSeconds = 0,
    this.completedAt,
  });

  bool get isPassed =>
      result == 'gold' || result == 'silver' || result == 'bronze';

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'stage_id': stageId,
        'attempt_number': attemptNumber,
        'result': result,
        'final_time_seconds': finalTimeSeconds,
        'medal': medal,
        'time_spent_seconds': timeSpentSeconds,
        'completed_at': completedAt,
      };

  factory SessionModel.fromMap(Map<String, dynamic> m) => SessionModel(
        id: m['id'] as int?,
        userId: m['user_id'] as int,
        stageId: m['stage_id'] as int,
        attemptNumber: (m['attempt_number'] as int?) ?? 1,
        result: m['result'] as String,
        finalTimeSeconds: m['final_time_seconds'] as int?,
        medal: m['medal'] as String?,
        timeSpentSeconds: (m['time_spent_seconds'] as int?) ?? 0,
        completedAt: m['completed_at'] as String?,
      );
}
