import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'seeds/greece_questions.dart';
import 'seeds/uk_questions.dart';
import 'seeds/france_questions.dart';
import '../../core/constants/app_colors.dart';

class DatabaseHelper {
  static const _dbName = 'rally_world_tour.db';
  static const _dbVersion = 4;

  // Singleton
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createTables(db);
    await _seedStages(db);
    await _seedQuestions(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Drop all tables and recreate — wipes all data, starts fresh.
    await db.execute('PRAGMA foreign_keys = OFF');
    for (final t in [
      'player_answers',
      'sessions',
      'briefing_sessions',
      'championship_attempts',
      'user_stage_progress',
      'users',
      'questions',
      'stages',
    ]) {
      await db.execute('DROP TABLE IF EXISTS $t');
    }
    await db.execute('PRAGMA foreign_keys = ON');
    await _createTables(db);
    await _seedStages(db);
    await _seedQuestions(db);
  }

  // ──────────────────────────────────────────────────────────────
  // Schema
  // ──────────────────────────────────────────────────────────────

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        username     TEXT    UNIQUE NOT NULL,
        password_hash TEXT   NOT NULL,
        created_at   TEXT    NOT NULL,
        last_login   TEXT
      )
    ''');

    // stages — global, seeded once, no user data
    await db.execute('''
      CREATE TABLE stages (
        id               INTEGER PRIMARY KEY,
        name             TEXT    NOT NULL,
        country          TEXT    NOT NULL,
        country_code     TEXT    NOT NULL,
        description      TEXT    NOT NULL,
        flag_emoji       TEXT    NOT NULL,
        background_color INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_stage_progress (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id          INTEGER NOT NULL,
        stage_id         INTEGER NOT NULL,
        is_unlocked      INTEGER NOT NULL DEFAULT 0,
        best_medal       TEXT,
        best_time_seconds INTEGER,
        completion_count INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (user_id)  REFERENCES users(id),
        UNIQUE(user_id, stage_id)
      )
    ''');

    // questions — global, seeded once
    await db.execute('''
      CREATE TABLE questions (
        id             INTEGER PRIMARY KEY,
        stage_id       INTEGER NOT NULL,
        question_text  TEXT    NOT NULL,
        option_a       TEXT    NOT NULL,
        option_b       TEXT    NOT NULL,
        option_c       TEXT    NOT NULL,
        option_d       TEXT    NOT NULL,
        correct_option TEXT    NOT NULL,
        difficulty     INTEGER NOT NULL DEFAULT 1,
        topic_tag      TEXT    NOT NULL,
        hint           TEXT    NOT NULL,
        explanation    TEXT    NOT NULL,
        times_shown    INTEGER NOT NULL DEFAULT 0,
        times_wrong    INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (stage_id) REFERENCES stages(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sessions (
        id                 INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id            INTEGER NOT NULL,
        stage_id           INTEGER NOT NULL,
        attempt_number     INTEGER NOT NULL,
        result             TEXT    NOT NULL,
        final_time_seconds INTEGER,
        medal              TEXT,
        time_spent_seconds INTEGER NOT NULL DEFAULT 0,
        completed_at       TEXT,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE player_answers (
        id                 INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id         INTEGER NOT NULL,
        user_id            INTEGER NOT NULL,
        question_id        INTEGER NOT NULL,
        chosen_option      TEXT,
        is_correct         INTEGER NOT NULL,
        time_taken_seconds INTEGER,
        hint_used          INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (session_id) REFERENCES sessions(id),
        FOREIGN KEY (user_id)    REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE briefing_sessions (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id          INTEGER NOT NULL,
        stage_id         INTEGER NOT NULL,
        date             TEXT    NOT NULL,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE championship_attempts (
        id                 INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id            INTEGER NOT NULL,
        date               TEXT    NOT NULL,
        total_score        INTEGER NOT NULL,
        greece_score       INTEGER NOT NULL,
        uk_score           INTEGER NOT NULL,
        france_score       INTEGER NOT NULL,
        wrong_question_ids TEXT    NOT NULL DEFAULT '',
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_questions_stage ON questions(stage_id)');
    await db.execute(
        'CREATE INDEX idx_sessions_user_stage ON sessions(user_id, stage_id)');
    await db.execute(
        'CREATE INDEX idx_answers_session ON player_answers(session_id)');
  }

  // ──────────────────────────────────────────────────────────────
  // Stage seed data (global — no user columns)
  // ──────────────────────────────────────────────────────────────

  Future<void> _seedStages(Database db) async {
    final stages = [
      {
        'id': 1,
        'name': 'Stage 1 – Athens Sprint',
        'country': 'Greece',
        'country_code': 'GR',
        'description':
            'Race through the cradle of Western civilisation. Answer questions on Greek mythology, ancient history, and culture to keep your tyres intact.',
        'flag_emoji': '🇬🇷',
        'background_color': AppColors.greece.toARGB32(),
      },
      {
        'id': 2,
        'name': 'Stage 2 – British Highlands',
        'country': 'United Kingdom',
        'country_code': 'GB',
        'description':
            'Navigate misty highland roads. Prove your knowledge of British monarchy, the Empire, and literary giants to avoid punctures.',
        'flag_emoji': '🇬🇧',
        'background_color': AppColors.uk.toARGB32(),
      },
      {
        'id': 3,
        'name': 'Stage 3 – French Riviera Rush',
        'country': 'France',
        'country_code': 'FR',
        'description':
            'Blast along sun-drenched coastal roads. Show your mastery of the French Revolution, Napoleon, and French culture to reach the finish.',
        'flag_emoji': '🇫🇷',
        'background_color': AppColors.france.toARGB32(),
      },
    ];

    final batch = db.batch();
    for (final s in stages) {
      batch.insert('stages', s);
    }
    await batch.commit(noResult: true);
  }

  // ──────────────────────────────────────────────────────────────
  // Question seed data
  // ──────────────────────────────────────────────────────────────

  Future<void> _seedQuestions(Database db) async {
    final all = [...greeceQuestions, ...ukQuestions, ...franceQuestions];
    final batch = db.batch();
    for (final q in all) {
      batch.insert('questions', {
        ...q,
        'times_shown': 0,
        'times_wrong': 0,
      });
    }
    await batch.commit(noResult: true);
  }

  // ──────────────────────────────────────────────────────────────
  // Generic helpers
  // ──────────────────────────────────────────────────────────────

  Future<int> insert(String table, Map<String, dynamic> row) async {
    final db = await database;
    return db.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> values,
    String where,
    List<Object> whereArgs,
  ) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  Future<List<Map<String, dynamic>>> rawQuery(
    String sql, [
    List<Object?>? args,
  ]) async {
    final db = await database;
    return db.rawQuery(sql, args);
  }

  Future<int> rawUpdate(String sql, [List<Object?>? args]) async {
    final db = await database;
    return db.rawUpdate(sql, args);
  }

  Future<void> close() async => _db?.close();
}
