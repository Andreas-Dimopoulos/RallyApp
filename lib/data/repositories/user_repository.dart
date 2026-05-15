import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/user_model.dart';
import '../models/stage_model.dart';

class UserRepository {
  final DatabaseHelper _db;
  UserRepository({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  // ── Password hashing ────────────────────────────────────────────

  static String hashPassword(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  // ── User lookup / creation ──────────────────────────────────────

  Future<UserModel?> getUserByUsername(String username) async {
    final rows = await _db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );
    return rows.isEmpty ? null : UserModel.fromMap(rows.first);
  }

  Future<bool> usernameExists(String username) async {
    final rows = await _db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> createUser(String username, String passwordHash) async {
    return _db.insert('users', {
      'username': username,
      'password_hash': passwordHash,
      'created_at': DateTime.now().toIso8601String(),
      'last_login': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateLastLogin(int userId) async {
    await _db.update(
      'users',
      {'last_login': DateTime.now().toIso8601String()},
      'id = ?',
      [userId],
    );
  }

  // ── Stage progress initialisation ──────────────────────────────

  /// Creates 3 user_stage_progress rows for a new user.
  /// Stage 1 starts unlocked; stages 2 & 3 start locked.
  Future<void> initUserStageProgress(int userId) async {
    final batch = (await _db.database).batch();
    for (int stageId = 1; stageId <= 3; stageId++) {
      batch.insert(
        'user_stage_progress',
        {
          'user_id': userId,
          'stage_id': stageId,
          'is_unlocked': stageId == 1 ? 1 : 0,
          'best_medal': null,
          'best_time_seconds': null,
          'completion_count': 0,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  // ── Stage progress queries ──────────────────────────────────────

  /// Returns all 3 stages joined with this user's progress.
  Future<List<StageModel>> getAllStagesWithProgress(int userId) async {
    final rows = await _db.rawQuery('''
      SELECT s.id, s.name, s.country, s.country_code, s.description,
             s.flag_emoji, s.background_color,
             COALESCE(usp.is_unlocked, 0)  AS is_unlocked,
             usp.best_medal,
             usp.best_time_seconds,
             COALESCE(usp.completion_count, 0) AS completion_count
      FROM stages s
      LEFT JOIN user_stage_progress usp
             ON usp.stage_id = s.id AND usp.user_id = ?
      ORDER BY s.id ASC
    ''', [userId]);
    return rows.map(StageModel.fromMap).toList();
  }

  /// Returns a single stage joined with user progress.
  Future<StageModel?> getStageWithProgress(int userId, int stageId) async {
    final rows = await _db.rawQuery('''
      SELECT s.id, s.name, s.country, s.country_code, s.description,
             s.flag_emoji, s.background_color,
             COALESCE(usp.is_unlocked, 0)  AS is_unlocked,
             usp.best_medal,
             usp.best_time_seconds,
             COALESCE(usp.completion_count, 0) AS completion_count
      FROM stages s
      LEFT JOIN user_stage_progress usp
             ON usp.stage_id = s.id AND usp.user_id = ?
      WHERE s.id = ?
    ''', [userId, stageId]);
    return rows.isEmpty ? null : StageModel.fromMap(rows.first);
  }

  // ── Stage progress updates ──────────────────────────────────────

  Future<void> unlockNextStage(int userId, int stageId) async {
    final nextId = stageId + 1;
    if (nextId > 3) return;
    await _db.rawUpdate('''
      INSERT INTO user_stage_progress (user_id, stage_id, is_unlocked)
      VALUES (?, ?, 1)
      ON CONFLICT(user_id, stage_id) DO UPDATE SET is_unlocked = 1
    ''', [userId, nextId]);
  }

  Future<void> updateBestProgress(
    int userId,
    int stageId,
    String medal,
    int timeSeconds,
  ) async {
    final row = await _db.rawQuery('''
      SELECT best_medal, best_time_seconds, completion_count
      FROM user_stage_progress
      WHERE user_id = ? AND stage_id = ?
    ''', [userId, stageId]);

    final current = row.isEmpty ? null : row.first;
    final currentMedal = current?['best_medal'] as String?;
    final currentTime = current?['best_time_seconds'] as int?;
    final currentCount = (current?['completion_count'] as int?) ?? 0;

    final medalRank = {'gold': 0, 'silver': 1, 'bronze': 2, 'dnf': 3};
    final newMedalIsBetter = currentMedal == null ||
        (medalRank[medal] ?? 99) < (medalRank[currentMedal] ?? 99);

    final newBestMedal = newMedalIsBetter ? medal : currentMedal;
    final newBestTime = (medal != 'dnf' &&
            (currentTime == null || timeSeconds < currentTime))
        ? timeSeconds
        : currentTime;

    await _db.rawUpdate('''
      INSERT INTO user_stage_progress
             (user_id, stage_id, is_unlocked, best_medal, best_time_seconds, completion_count)
      VALUES (?, ?, 1, ?, ?, ?)
      ON CONFLICT(user_id, stage_id) DO UPDATE SET
        best_medal        = excluded.best_medal,
        best_time_seconds = excluded.best_time_seconds,
        completion_count  = excluded.completion_count,
        is_unlocked       = 1
    ''', [userId, stageId, newBestMedal, newBestTime, currentCount + 1]);
  }

  Future<bool> isChampionshipUnlocked(int userId) async {
    final rows = await _db.rawQuery('''
      SELECT COUNT(*) AS cnt
      FROM user_stage_progress
      WHERE user_id = ?
        AND best_medal IS NOT NULL
        AND best_medal != 'dnf'
    ''', [userId]);
    return ((rows.first['cnt'] as int?) ?? 0) >= 3;
  }
}
