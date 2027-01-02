import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/core/database/app_database.dart';
import 'package:self_impromptu/core/firebase/progress_backup.dart';

void main() {
  test('Cloud snapshot covers every application table', () {
    final sql = [
      ...AppDatabase.schema,
      ...AppDatabase.projectV2,
      ...AppDatabase.goalsV3,
      ...AppDatabase.journalV4,
      ...AppDatabase.studyLibraryV5,
      ...AppDatabase.fitnessV6,
      ...AppDatabase.programmingV7,
      ...AppDatabase.studyArchiveV8,
      ...AppDatabase.fitnessSessionsV9,
      ...AppDatabase.fitnessProgressV10,
    ].join('\\n');
    final names = RegExp(r'CREATE TABLE (\\w+)').allMatches(sql)
        .map((match) => match.group(1)!).toSet();
    expect(ProgressBackup.tables.toSet(), names);
    expect(ProgressBackup.tables.length, names.length);
  });

  test('Cloud restore inserts parents before foreign-key children', () {
    final tables = ProgressBackup.tables;
    const dependencies = {
      'habit_logs': ['habits'],
      'fitness_program_sessions': ['fitness_program_enrollments'],
      'workouts': ['fitness_program_sessions'],
      'fitness_exercise_logs': ['fitness_program_sessions'],
      'tasks': ['projects'],
      'subtasks': ['tasks'],
      'work_logs': ['projects', 'tasks'],
      'milestones': ['goals'],
    };
    for (final entry in dependencies.entries) {
      for (final parent in entry.value) {
        expect(tables.indexOf(parent), greaterThanOrEqualTo(0));
        expect(tables.indexOf(entry.key), greaterThan(tables.indexOf(parent)),
            reason: '${entry.key} must follow $parent');
      }
    }
  });
}
