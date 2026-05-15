import '../database/database_helper.dart';
import '../models/championship_attempt.dart';

class StatsRepository {
  final DatabaseHelper _db;
  StatsRepository({DatabaseHelper? db})
      : _db = db ?? DatabaseHelper.instance;

  /// Aggregate stats across all completed sessions for this user.
  Future<Map<String, dynamic>> globalStats(int userId) async {
    final rows = await _db.rawQuery('''
      SELECT
        COUNT(*)                                           AS total_sessions,
        SUM(CASE WHEN result = 'gold'   THEN 1 ELSE 0 END) AS golds,
        SUM(CASE WHEN result = 'silver' THEN 1 ELSE 0 END) AS silvers,
        SUM(CASE WHEN result = 'bronze' THEN 1 ELSE 0 END) AS bronzes,
        SUM(CASE WHEN result = 'dnf'    THEN 1 ELSE 0 END) AS dnfs,
        AVG(CASE WHEN result != 'dnf' THEN final_time_seconds END) AS avg_time
      FROM sessions
      WHERE user_id = ?
    ''', [userId]);
    final hintRows = await _db.rawQuery(
      'SELECT COUNT(*) AS total_hints FROM player_answers WHERE user_id = ? AND hint_used = 1',
      [userId],
    );
    final stats = Map<String, dynamic>.from(rows.isEmpty ? {} : rows.first);
    stats['total_hints'] = (hintRows.first['total_hints'] as int?) ?? 0;
    return stats;
  }

  /// Per-stage accuracy for this user.
  Future<List<Map<String, dynamic>>> stageAccuracy(int userId) async {
    return _db.rawQuery('''
      SELECT
        s.id                                            AS stage_id,
        s.name                                          AS stage_name,
        s.flag_emoji,
        COUNT(pa.id)                                    AS total_answers,
        SUM(pa.is_correct)                              AS correct_answers,
        CASE WHEN COUNT(pa.id) = 0 THEN 0.0
             ELSE CAST(SUM(pa.is_correct) AS REAL) / COUNT(pa.id)
        END                                             AS accuracy
      FROM stages s
      LEFT JOIN sessions se ON se.stage_id = s.id AND se.user_id = ?
      LEFT JOIN player_answers pa ON pa.session_id = se.id
      GROUP BY s.id
      ORDER BY s.id
    ''', [userId]);
  }

  /// Most frequently wrong questions across all users (global signal).
  Future<List<Map<String, dynamic>>> hardestQuestions({int limit = 5}) async {
    return _db.rawQuery('''
      SELECT id, stage_id, question_text, topic_tag,
             times_shown, times_wrong,
             CASE WHEN times_shown = 0 THEN 0.0
                  ELSE CAST(times_wrong AS REAL) / times_shown
             END AS error_rate
      FROM questions
      WHERE times_shown > 0
      ORDER BY error_rate DESC
      LIMIT ?
    ''', [limit]);
  }

  /// Best completed race time (MIN final_time_seconds) per stage for this user.
  Future<List<Map<String, dynamic>>> bestTimesPerStage(int userId) =>
      _db.rawQuery('''
        SELECT stage_id, MIN(final_time_seconds) AS best_time
        FROM sessions
        WHERE user_id = ?
          AND result IN ('gold','silver','bronze')
          AND final_time_seconds IS NOT NULL
        GROUP BY stage_id
        ORDER BY stage_id
      ''', [userId]);

  /// Wrong answer count per topic tag for this user, top 8.
  Future<List<Map<String, dynamic>>> topicWrongCounts(int userId) =>
      _db.rawQuery('''
        SELECT q.topic_tag, COUNT(*) AS wrong_count
        FROM player_answers pa
        JOIN questions q ON q.id = pa.question_id
        WHERE pa.user_id = ? AND pa.is_correct = 0
        GROUP BY q.topic_tag
        ORDER BY wrong_count DESC
        LIMIT 8
      ''', [userId]);

  /// All completed session times per stage for this user, chronological.
  Future<List<Map<String, dynamic>>> sessionTimeSeries(int userId) =>
      _db.rawQuery('''
        SELECT stage_id, final_time_seconds AS total_time_seconds, completed_at AS started_at
        FROM sessions
        WHERE user_id = ?
          AND result IS NOT NULL
          AND final_time_seconds IS NOT NULL
        ORDER BY stage_id ASC, completed_at ASC
      ''', [userId]);

  /// Total wrong answers per stage for this user (player_answers level).
  Future<List<Map<String, dynamic>>> wrongAnswersPerStage(int userId) =>
      _db.rawQuery('''
        SELECT se.stage_id, COUNT(*) AS wrong_count
        FROM player_answers pa
        JOIN sessions se ON se.id = pa.session_id
        WHERE pa.user_id = ? AND pa.is_correct = 0
        GROUP BY se.stage_id
        ORDER BY se.stage_id
      ''', [userId]);

  /// Distinct topic tags the user got wrong in their most recent session
  /// for [stageId].
  Future<List<String>> lastFailedTopics(int userId, int stageId) async {
    final rows = await _db.rawQuery('''
      SELECT DISTINCT q.topic_tag
      FROM player_answers pa
      JOIN questions q  ON q.id  = pa.question_id
      JOIN sessions  se ON se.id = pa.session_id
      WHERE se.stage_id = ?
        AND se.user_id  = ?
        AND pa.is_correct = 0
        AND se.id = (
          SELECT id FROM sessions
          WHERE stage_id = ? AND user_id = ?
          ORDER BY completed_at DESC
          LIMIT 1
        )
    ''', [stageId, userId, stageId, userId]);
    return rows.map((r) => r['topic_tag'] as String).toList();
  }

  // ── Briefing time tracking ──────────────────────────────────────

  Future<void> recordBriefingSession(
      int userId, int stageId, int durationSeconds) async {
    await _db.insert('briefing_sessions', {
      'user_id': userId,
      'stage_id': stageId,
      'date': DateTime.now().toIso8601String(),
      'duration_seconds': durationSeconds,
    });
  }

  Future<int> getTotalBriefingTime(int userId) async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(duration_seconds), 0) AS total FROM briefing_sessions WHERE user_id = ?',
      [userId],
    );
    return (rows.first['total'] as int?) ?? 0;
  }

  Future<Map<int, int>> getBriefingTimePerStage(int userId) async {
    final rows = await _db.rawQuery('''
      SELECT stage_id, SUM(duration_seconds) AS total_seconds
      FROM briefing_sessions
      WHERE user_id = ?
      GROUP BY stage_id
    ''', [userId]);
    return {
      for (final r in rows)
        r['stage_id'] as int: (r['total_seconds'] as int?) ?? 0,
    };
  }

  Future<Map<int, int>> getBriefingVisitsPerStage(int userId) async {
    final rows = await _db.rawQuery('''
      SELECT stage_id, COUNT(*) AS visit_count
      FROM briefing_sessions
      WHERE user_id = ?
      GROUP BY stage_id
    ''', [userId]);
    return {
      for (final r in rows)
        r['stage_id'] as int: (r['visit_count'] as int?) ?? 0,
    };
  }

  // ── Championship quiz stats ─────────────────────────────────────

  Future<List<ChampionshipAttempt>> getChampionshipAttempts(
      int userId) async {
    final rows = await _db.query(
      'championship_attempts',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date ASC',
    );
    return rows.map(ChampionshipAttempt.fromMap).toList();
  }

  Future<int> getBestChampionshipScore(int userId) async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(MAX(total_score), 0) AS best FROM championship_attempts WHERE user_id = ?',
      [userId],
    );
    return (rows.first['best'] as int?) ?? 0;
  }

  Future<List<MapEntry<String, int>>> getChampionshipWeakTopics(
      int userId, {int top = 3}) async {
    final rows = await _db.query(
      'championship_attempts',
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    final idCounts = <int, int>{};
    for (final row in rows) {
      final raw = row['wrong_question_ids'] as String? ?? '';
      for (final id
          in raw.split(',').where((s) => s.isNotEmpty).map(int.parse)) {
        idCounts[id] = (idCounts[id] ?? 0) + 1;
      }
    }
    if (idCounts.isEmpty) return [];

    final uniqueIds = idCounts.keys.toList();
    final placeholders = List.filled(uniqueIds.length, '?').join(',');
    final qRows = await _db.rawQuery(
      'SELECT id, topic_tag FROM questions WHERE id IN ($placeholders)',
      uniqueIds,
    );

    final topicCounts = <String, int>{};
    for (final r in qRows) {
      final qId = r['id'] as int;
      final tag = r['topic_tag'] as String;
      topicCounts[tag] = (topicCounts[tag] ?? 0) + (idCounts[qId] ?? 0);
    }

    final sorted = topicCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(top).toList();
  }
}
