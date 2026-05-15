import '../database/database_helper.dart';
import '../models/session_model.dart';
import '../models/player_answer.dart';

class SessionRepository {
  final DatabaseHelper _db;
  SessionRepository({DatabaseHelper? db})
      : _db = db ?? DatabaseHelper.instance;

  Future<int> createSession(SessionModel s) =>
      _db.insert('sessions', s.toMap());

  Future<void> saveAnswer(PlayerAnswer a) async {
    await _db.insert('player_answers', a.toMap());
  }

  /// All completed sessions for a user+stage, newest first.
  Future<List<SessionModel>> getSessionsByStage(
      int userId, int stageId) async {
    final rows = await _db.query(
      'sessions',
      where: 'user_id = ? AND stage_id = ? AND result != ?',
      whereArgs: [userId, stageId, 'in_progress'],
      orderBy: 'completed_at DESC',
    );
    return rows.map(SessionModel.fromMap).toList();
  }

  Future<List<PlayerAnswer>> getAnswersForSession(int sessionId) async {
    final rows = await _db.query(
      'player_answers',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'id ASC',
    );
    return rows.map(PlayerAnswer.fromMap).toList();
  }

  Future<int> getAttemptCount(int userId, int stageId) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM sessions WHERE user_id = ? AND stage_id = ?',
      [userId, stageId],
    );
    return (rows.first['cnt'] as int?) ?? 0;
  }
}
