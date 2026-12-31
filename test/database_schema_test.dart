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
}
