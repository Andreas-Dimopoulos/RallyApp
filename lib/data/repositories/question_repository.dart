import '../database/database_helper.dart';
import '../models/question.dart';

class QuestionRepository {
  final DatabaseHelper _db;
  QuestionRepository({DatabaseHelper? db})
      : _db = db ?? DatabaseHelper.instance;

  Future<List<Question>> getByStage(int stageId) async {
    final rows = await _db.query(
      'questions',
      where: 'stage_id = ?',
      whereArgs: [stageId],
    );
    return rows.map(Question.fromMap).toList();
  }

  Future<Question?> getById(int id) async {
    final rows = await _db.query(
      'questions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Question.fromMap(rows.first);
  }

  /// Increment times_shown; also increment times_wrong when wrong.
  Future<void> recordAnswer(int questionId, {required bool isCorrect}) async {
    if (isCorrect) {
      await _db.rawUpdate(
        'UPDATE questions SET times_shown = times_shown + 1 WHERE id = ?',
        [questionId],
      );
    } else {
      await _db.rawUpdate(
        'UPDATE questions '
        'SET times_shown = times_shown + 1, times_wrong = times_wrong + 1 '
        'WHERE id = ?',
        [questionId],
      );
    }
  }

  /// Error rates per topic_tag for a given stage — used by adaptive learner.
  Future<Map<String, double>> topicErrorRates(int stageId) async {
    final rows = await _db.rawQuery('''
      SELECT topic_tag,
             SUM(times_shown) AS shown,
             SUM(times_wrong) AS wrong
      FROM questions
      WHERE stage_id = ?
      GROUP BY topic_tag
    ''', [stageId]);

    return {
      for (final r in rows)
        r['topic_tag'] as String: (r['shown'] as int) == 0
            ? 0.0
            : (r['wrong'] as int) / (r['shown'] as int),
    };
  }
}
