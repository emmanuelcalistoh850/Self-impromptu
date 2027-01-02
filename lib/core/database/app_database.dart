import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class AppDatabase {
  static const int schemaVersion = 8;
  AppDatabase._();
  static final instance = AppDatabase._();
  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open().catchError((Object e) {
    _opening = null;
    throw e;
  });

  Future<Database> _open() async {
    final path = await databasePath;
    return openDatabase(path, version: schemaVersion,
      onConfigure: (db) async { await db.execute('PRAGMA foreign_keys = ON'); },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) { for (final sql in projectV2) { await db.execute(sql); } }
        if (oldVersion < 3) { for (final sql in goalsV3) { await db.execute(sql); } }
        if (oldVersion < 4) { for (final sql in journalV4) { await db.execute(sql); } }
        if (oldVersion < 5) { for (final sql in studyLibraryV5) { await db.execute(sql); } }
        if (oldVersion < 6) { for (final sql in fitnessV6) { await db.execute(sql); } }
        if (oldVersion < 7) { for (final sql in programmingV7) { await db.execute(sql); } }
        if (oldVersion < 8) { for (final sql in studyArchiveV8) { await db.execute(sql); } }
      },
      onCreate: (db, version) async {
        for (final sql in schema) { await db.execute(sql); }
        for (final sql in projectV2) { await db.execute(sql); }
        for (final sql in goalsV3) { await db.execute(sql); }
        for (final sql in journalV4) { await db.execute(sql); }
        for (final sql in studyLibraryV5) { await db.execute(sql); }
        for (final sql in fitnessV6) { await db.execute(sql); }
        for (final sql in programmingV7) { await db.execute(sql); }
        for (final sql in studyArchiveV8) { await db.execute(sql); }
      },
    );
  }

  static Future<String> get databasePath async =>
      p.join(await getDatabasesPath(), 'self_impromptu.db');

  Future<void> checkpoint() async {
    final opening=_opening;
    if(opening==null)return;
    final db=await opening;
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
  }

  Future<void> close() async {
    final opening=_opening;
    if(opening==null)return;
    try {
      final db=await opening;
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      await db.close();
    } finally {
      _opening=null;
    }
  }

  static const goalsV3 = <String>[
    "ALTER TABLE goals ADD COLUMN category TEXT NOT NULL DEFAULT 'Personal'",
    "ALTER TABLE goals ADD COLUMN priority TEXT NOT NULL DEFAULT 'medium'",
    "ALTER TABLE goals ADD COLUMN period TEXT NOT NULL DEFAULT 'monthly'",
    "ALTER TABLE goals ADD COLUMN notes TEXT NOT NULL DEFAULT ''",
    "CREATE TABLE milestones (id INTEGER PRIMARY KEY AUTOINCREMENT, goal_id INTEGER NOT NULL REFERENCES goals(id) ON DELETE CASCADE, title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0 CHECK(done IN (0,1)))",
    "CREATE INDEX idx_milestones_goal ON milestones(goal_id)",
    "ALTER TABLE journal ADD COLUMN achievements TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE journal ADD COLUMN lessons TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE journal ADD COLUMN tomorrow TEXT NOT NULL DEFAULT ''",
  ];

  // Existing books remain in study; newly imported books explicitly start in the archive.
  static const studyArchiveV8 = <String>[
    'ALTER TABLE books ADD COLUMN in_study INTEGER NOT NULL DEFAULT 1 CHECK(in_study IN (0,1))',
  ];

  static const studyLibraryV5 = <String>[
    'ALTER TABLE study_sessions ADD COLUMN actual_minutes INTEGER CHECK(actual_minutes IS NULL OR actual_minutes >= 0)',
    "ALTER TABLE study_sessions ADD COLUMN completed_at TEXT",
    "ALTER TABLE study_sessions ADD COLUMN notes TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE books ADD COLUMN author TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE books ADD COLUMN subject TEXT NOT NULL DEFAULT ''",
    'ALTER TABLE books ADD COLUMN total_pages INTEGER CHECK(total_pages IS NULL OR total_pages > 0)',
    'ALTER TABLE books ADD COLUMN current_page INTEGER NOT NULL DEFAULT 0 CHECK(current_page >= 0)',
  ];

  static const programmingV7 = <String>[
    'ALTER TABLE work_logs ADD COLUMN task_id INTEGER REFERENCES tasks(id) ON DELETE SET NULL',
    "ALTER TABLE work_logs ADD COLUMN language TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE work_logs ADD COLUMN description TEXT NOT NULL DEFAULT ''",
  ];

  static const fitnessV6 = <String>[
    'ALTER TABLE habits ADD COLUMN target_days_per_week INTEGER NOT NULL DEFAULT 7 CHECK(target_days_per_week BETWEEN 1 AND 7)',
    'ALTER TABLE workouts ADD COLUMN sets INTEGER CHECK(sets IS NULL OR sets BETWEEN 1 AND 100)',
    'ALTER TABLE workouts ADD COLUMN reps INTEGER CHECK(reps IS NULL OR reps BETWEEN 1 AND 1000)',
    'ALTER TABLE workouts ADD COLUMN rounds INTEGER CHECK(rounds IS NULL OR rounds BETWEEN 1 AND 100)',
    'ALTER TABLE workouts ADD COLUMN intensity INTEGER CHECK(intensity IS NULL OR intensity BETWEEN 1 AND 10)',
    'ALTER TABLE sleep_logs ADD COLUMN quality INTEGER CHECK(quality IS NULL OR quality BETWEEN 1 AND 5)',
  ];

  static const journalV4 = <String>[
    'ALTER TABLE journal ADD COLUMN mood INTEGER CHECK(mood IS NULL OR mood BETWEEN 1 AND 5)',
    'ALTER TABLE journal ADD COLUMN productivity INTEGER CHECK(productivity IS NULL OR productivity BETWEEN 1 AND 5)',
  ];

  static const projectV2 = <String>[
    "ALTER TABLE tasks ADD COLUMN priority TEXT NOT NULL DEFAULT 'medium'",
    "ALTER TABLE projects ADD COLUMN notes TEXT NOT NULL DEFAULT ''",
    "CREATE TABLE subtasks (id INTEGER PRIMARY KEY AUTOINCREMENT, task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE, title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0)",
    "CREATE INDEX idx_subtasks_task ON subtasks(task_id)",
  ];

  static const schema = <String>[
    'CREATE TABLE study_sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, subject TEXT NOT NULL DEFAULT "", starts_at TEXT NOT NULL, ends_at TEXT NOT NULL, status TEXT NOT NULL DEFAULT "planned")',
    'CREATE TABLE books (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, format TEXT NOT NULL, relative_path TEXT NOT NULL, progress REAL NOT NULL DEFAULT 0 CHECK(progress >= 0 AND progress <= 1))',
    'CREATE TABLE habits (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, frequency TEXT NOT NULL DEFAULT "daily", archived INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE habit_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE, date TEXT NOT NULL, completed INTEGER NOT NULL DEFAULT 1, UNIQUE(habit_id,date))',
    'CREATE TABLE workouts (id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT NOT NULL, activity TEXT NOT NULL, duration_minutes INTEGER NOT NULL CHECK(duration_minutes >= 0), notes TEXT)',
    'CREATE TABLE sleep_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, start_at TEXT NOT NULL, end_at TEXT NOT NULL, notes TEXT)',
    'CREATE TABLE projects (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, status TEXT NOT NULL DEFAULT "active")',
    'CREATE TABLE tasks (id INTEGER PRIMARY KEY AUTOINCREMENT, project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE, title TEXT NOT NULL, due_at TEXT, status TEXT NOT NULL DEFAULT "open")',
    'CREATE TABLE work_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE, start_at TEXT NOT NULL, end_at TEXT)',
    'CREATE TABLE goals (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, target_date TEXT, status TEXT NOT NULL DEFAULT "active")',
    'CREATE TABLE journal (id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT NOT NULL, content TEXT NOT NULL)',
    'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    'CREATE INDEX idx_study_start ON study_sessions(starts_at)',
    'CREATE INDEX idx_tasks_project ON tasks(project_id)',
  ];
}
