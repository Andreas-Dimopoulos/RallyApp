import '../database/database_helper.dart';
import '../models/championship_attempt.dart';

class ChampionshipRepository {
  final DatabaseHelper _db;
  ChampionshipRepository({DatabaseHelper? db})
      : _db = db ?? DatabaseHelper.instance;

  Future<int> saveAttempt(int userId, ChampionshipAttempt attempt) {
    final map = attempt.toMap();
    map['user_id'] = userId;
    return _db.insert('championship_attempts', map);
  }

  Future<ChampionshipAttempt?> getBestAttempt(int userId) async {
    final rows = await _db.query(
      'championship_attempts',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'total_score DESC, date DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : ChampionshipAttempt.fromMap(rows.first);
  }

  Future<int> getAttemptCount(int userId) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM championship_attempts WHERE user_id = ?',
      [userId],
    );
    return (rows.first['cnt'] as int?) ?? 0;
  }
}
