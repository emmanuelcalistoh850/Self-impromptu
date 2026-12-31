import '../../core/database/app_database.dart';

class ProjectRepository {
  Future<List<Map<String,Object?>>> projects() async {
    final db=await AppDatabase.instance.database;
    return db.rawQuery("""SELECT p.*, COUNT(t.id) AS total,
      COALESCE(SUM(CASE WHEN t.status='done' THEN 1 ELSE 0 END),0) AS completed,
      COALESCE(SUM(CASE WHEN t.due_at IS NOT NULL AND t.due_at < date('now') AND t.status!='done' THEN 1 ELSE 0 END),0) AS overdue,
      COALESCE((SELECT SUM(CAST((julianday(COALESCE(w.end_at,datetime('now'))) - julianday(w.start_at))*1440 AS INTEGER))
        FROM work_logs w WHERE w.project_id=p.id AND
        (w.end_at IS NULL OR julianday(w.end_at)>julianday(w.start_at))),0) AS tracked_minutes
      FROM projects p LEFT JOIN tasks t ON t.project_id=p.id
      GROUP BY p.id ORDER BY p.id DESC""");
  }
  Future<List<Map<String,Object?>>> tasks(int project) async {
    final db=await AppDatabase.instance.database;
    return db.query('tasks',where:'project_id=?',whereArgs:[project],orderBy:'id DESC');
  }
  Future<void> createProject(String title,String notes) async {
    if(title.trim().isEmpty) throw ArgumentError('Project title required');
    await (await AppDatabase.instance.database).insert('projects',{'title':title.trim(),'notes':notes.trim()});
  }
  Future<void> updateProject(int id,String status,String notes) async {
    if(!['active','completed','archived'].contains(status)) throw ArgumentError('Invalid status');
    await (await AppDatabase.instance.database).update('projects',{'status':status,'notes':notes},where:'id=?',whereArgs:[id]);
  }
  Future<void> addTask(int project,String title,String priority,String? due) async {
    if(title.trim().isEmpty || !['low','medium','high'].contains(priority)) throw ArgumentError('Invalid task');
    await (await AppDatabase.instance.database).insert('tasks',{'project_id':project,'title':title.trim(),'priority':priority,'due_at':due});
  }
  Future<void> updateTask(int id,String title,String priority,String? due) async {
    if(title.trim().isEmpty || !['low','medium','high'].contains(priority)) throw ArgumentError('Invalid task');
    await (await AppDatabase.instance.database).update('tasks',{
      'title':title.trim(),'priority':priority,'due_at':due,
    },where:'id=?',whereArgs:[id]);
  }
  Future<void> status(int id,String status) async {
    if(!['open','doing','done'].contains(status)) throw ArgumentError('Invalid status');
    await (await AppDatabase.instance.database).update('tasks',{'status':status},where:'id=?',whereArgs:[id]);
  }
  Future<List<Map<String,Object?>>> subtasks(int id) async =>
    (await AppDatabase.instance.database).query('subtasks',where:'task_id=?',whereArgs:[id],orderBy:'id');
  Future<void> addSubtask(int id,String title) async {
    if(title.trim().isEmpty) throw ArgumentError('Title required');
    await (await AppDatabase.instance.database).insert('subtasks',{'task_id':id,'title':title.trim()});
  }
  Future<void> subtaskDone(int id,bool done) async {
    await (await AppDatabase.instance.database).update('subtasks',{'done':done?1:0},where:'id=?',whereArgs:[id]);
  }
  Future<void> start(
    int project, {
    int? taskId,
    String language='',
    String description='',
  }) async {
    final db=await AppDatabase.instance.database;
    if(language.length>40)throw ArgumentError('Language label must be 40 characters or fewer.');
    if(description.length>500)throw ArgumentError('Work description must be 500 characters or fewer.');
    await db.transaction((txn) async {
      final active=await txn.query('work_logs',where:'end_at IS NULL',limit:1);
      if(active.isNotEmpty)throw StateError('A timer is already running');
      if(taskId!=null){
        final task=await txn.query('tasks',columns:['id'],where:'id=? AND project_id=?',whereArgs:[taskId,project],limit:1);
        if(task.isEmpty)throw ArgumentError('The selected task does not belong to this project.');
      }
      await txn.insert('work_logs',{
        'project_id':project,
        'task_id':taskId,
        'language':language.trim(),
        'description':description.trim(),
        'start_at':DateTime.now().toUtc().toIso8601String(),
      });
    });
  }
  Future<void> stop(int project) async {
    await (await AppDatabase.instance.database).update('work_logs',{'end_at':DateTime.now().toUtc().toIso8601String()},where:'project_id=? AND end_at IS NULL',whereArgs:[project]);
  }
  Future<List<Map<String,Object?>>> logs(int project) async =>
    (await AppDatabase.instance.database).rawQuery(
      'SELECT w.*,t.title AS task_title FROM work_logs w '
      'LEFT JOIN tasks t ON t.id=w.task_id '
      'WHERE w.project_id=? ORDER BY w.id DESC',
      [project],
    );
}
