import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/core/database/app_database.dart';

void main() {
  test('Schema includes core tables and foreign keys', () {
    final schema = AppDatabase.schema.join('\n');
    for (final table in ['study_sessions', 'books', 'habits', 'habit_logs',
      'workouts', 'sleep_logs', 'projects', 'tasks', 'work_logs', 'goals',
      'journal', 'settings']) {
      expect(schema, contains('CREATE TABLE $table'));
    }
    expect(schema, contains('ON DELETE CASCADE'));
    expect(schema, contains('UNIQUE(habit_id,date)'));
  });

  test('Version 2 migration adds project task fields and subtasks', () {
    final migration = AppDatabase.projectV2.join('\n');
    expect(migration, contains('ALTER TABLE tasks ADD COLUMN priority'));
    expect(migration, contains('ALTER TABLE projects ADD COLUMN notes'));
    expect(migration, contains('CREATE TABLE subtasks'));
  });

  test('Version 3 migration adds goal metadata and journal sections', () {
    final migration = AppDatabase.goalsV3.join('\n');
    expect(migration, contains('ALTER TABLE goals ADD COLUMN category'));
    expect(migration, contains('CREATE TABLE milestones'));
    expect(migration, contains('ALTER TABLE journal ADD COLUMN achievements'));
  });

  test('Version 4 migration adds constrained journal ratings', () {
    final migration = AppDatabase.journalV4.join('\n');
    expect(migration, contains('mood INTEGER CHECK(mood IS NULL OR mood BETWEEN 1 AND 5)'));
    expect(migration, contains('productivity INTEGER CHECK(productivity IS NULL OR productivity BETWEEN 1 AND 5)'));
  });

  test('Version 5 migration adds study measurement and reading-page fields', () {
    final migration = AppDatabase.studyLibraryV5.join('\n');
    expect(migration, contains('ADD COLUMN actual_minutes'));
    expect(migration, contains('ADD COLUMN completed_at'));
    expect(migration, contains('ADD COLUMN total_pages'));
    expect(migration, contains('ADD COLUMN current_page'));
  });

  test('Version 6 migration adds fitness metrics and habit targets', () {
    final migration = AppDatabase.fitnessV6.join('\n');
    expect(migration, contains('target_days_per_week'));
    expect(migration, contains('ADD COLUMN sets'));
    expect(migration, contains('ADD COLUMN reps'));
    expect(migration, contains('ADD COLUMN rounds'));
    expect(migration, contains('ADD COLUMN intensity'));
    expect(migration, contains('ADD COLUMN quality'));
  });

  test('Version 7 migration adds programming work-log context', () {
    final migration = AppDatabase.programmingV7.join('\n');
    expect(migration, contains('ADD COLUMN task_id'));
    expect(migration, contains('ADD COLUMN language'));
    expect(migration, contains('ADD COLUMN description'));
  });

  test('Version 8 migration adds archive and Study membership', () {
    final migration = AppDatabase.studyArchiveV8.join('\n');
    expect(migration, contains('ALTER TABLE books ADD COLUMN in_study'));
    expect(migration, contains('DEFAULT 1'));
    expect(migration, contains('CHECK(in_study IN (0,1))'));
  });

  test('Version 9 migration adds structured fitness session storage', () {
    final migration = AppDatabase.fitnessSessionsV9.join('\n');
    expect(AppDatabase.schemaVersion, 9);
    expect(migration, contains('CREATE TABLE fitness_program_enrollments'));
    expect(migration, contains('CREATE TABLE fitness_program_sessions'));
    expect(migration, contains('CREATE TABLE fitness_exercise_logs'));
    expect(migration, contains('ALTER TABLE workouts ADD COLUMN fitness_session_id'));
  });

  test('Version 10 migration adds measurements and benchmarks with one user baseline', () {
    final migration = AppDatabase.fitnessProgressV10.join('\\n');
    expect(AppDatabase.schemaVersion, 10);
    expect(migration, contains('CREATE TABLE fitness_measurements'));
    expect(migration, contains('idx_fitness_weight_week'));
    expect(migration, contains('CREATE TABLE fitness_benchmarks'));
    expect(migration, contains("'pushups_max'"));
    expect(migration, contains("'user_baseline'"));
    expect(migration, contains("20,'reps'"));
    expect(migration, contains('ON CONFLICT(measurement_key,recorded_date)'));
  });
}
