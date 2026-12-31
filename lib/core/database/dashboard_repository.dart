import 'app_database.dart';

class DashboardRepository {
  Future<Map<String, int>> counts() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT (SELECT COUNT(*) FROM study_sessions WHERE status = 'planned') AS study,
             (SELECT COUNT(*) FROM projects WHERE status = 'active') AS projects,
             (SELECT COUNT(*) FROM habits WHERE archived = 0) AS habits,
             (SELECT COUNT(*) FROM goals WHERE status = 'active') AS goals
    ''');
    return Map<String, int>.from(rows.single);
  }
}
