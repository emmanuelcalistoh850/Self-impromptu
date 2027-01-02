import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';

/// Persistence boundary for structured fitness sessions. Planned targets remain
/// in the versioned programme; this repository stores actual performance only.
class FitnessSessionRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<int> createEnrollment({required String programKey,required int version,required DateTime startDate}) async {
    final db=await _db;
    return db.transaction((txn) async {
      await txn.update('fitness_program_enrollments',{'status':'paused'},where:"status='active'");
      return txn.insert('fitness_program_enrollments',{
        'program_key':programKey,'program_version':version,
        'start_date':_date(startDate),'status':'active',
      });
    });
  }

  Future<int?> activeEnrollmentId() async {
    final rows=await (await _db).query('fitness_program_enrollments',
      columns:['id'],where:"status='active'",orderBy:'id DESC',limit:1);
    return rows.isEmpty?null:rows.first['id'] as int;
  }

  Future<int> ensurePlannedSession({required int enrollmentId,required String sessionKey,
    required int week,required int weekday,required DateTime plannedDate}) async {
    final db=await _db;
    final date=_date(plannedDate);
    return db.transaction((txn) async {
      final found=await txn.query('fitness_program_sessions',columns:['id'],
        where:'enrollment_id=? AND planned_date=? AND session_key=?',
        whereArgs:[enrollmentId,date,sessionKey],limit:1);
      if(found.isNotEmpty)return found.first['id'] as int;
      return txn.insert('fitness_program_sessions',{
        'enrollment_id':enrollmentId,'session_key':sessionKey,
        'week_number':week,'weekday':weekday,'planned_date':date,
      });
    });
  }

  Future<void> start(int id,{DateTime? at}) async => _transition(id,'in_progress',{
    'started_at':(at??DateTime.now()).toIso8601String(),
  },allowed:['planned','paused']);

  Future<void> pause(int id) async => _transition(id,'paused',{},allowed:['in_progress']);

  Future<void> resume(int id,{DateTime? at}) async => _transition(id,'in_progress',{
    'started_at':(at??DateTime.now()).toIso8601String(),
  },allowed:['paused']);

  Future<void> skip(int id) async => _transition(id,'skipped',{},allowed:['planned','paused']);

  Future<void> cancel(int id) async => _transition(id,'cancelled',{},allowed:['planned','paused','in_progress']);

  Future<void> _transition(int id,String next,Map<String,Object?> values,{required List<String> allowed}) async {
    final db=await _db;
    final row=await db.query('fitness_program_sessions',columns:['status'],where:'id=?',whereArgs:[id],limit:1);
    if(row.isEmpty)throw StateError('Training session not found.');
    final current=row.first['status'] as String;
    if(!allowed.contains(current))throw StateError('Cannot change a $current session to $next.');
    await db.update('fitness_program_sessions',{'status':next,...values},where:'id=? AND status=?',whereArgs:[id,current]);
  }

  Future<void> logExercise(int sessionId,{required String exerciseKey,required int sequence,
    int? sets,int? reps,int? holdSeconds,int? rounds,int? durationSeconds,int? effort,String notes=''}) async {
    final db=await _db;
    final rows=await db.query('fitness_program_sessions',columns:['status'],where:'id=?',whereArgs:[sessionId],limit:1);
    if(rows.isEmpty)throw StateError('Training session not found.');
    if(rows.first['status']!='in_progress'&&rows.first['status']!='paused'){
      throw StateError('Exercise results can only be recorded for an active or paused session.');
    }
    await db.insert('fitness_exercise_logs',{
      'session_id':sessionId,'exercise_key':exerciseKey,'sequence':sequence,
      'actual_sets':sets,'actual_reps':reps,'hold_seconds':holdSeconds,
      'rounds':rounds,'duration_seconds':durationSeconds,'effort':effort,'notes':notes,
    });
  }

  Future<void> complete(int id,{required int actualMinutes,int? effort,String notes='',DateTime? at}) async {
    if(actualMinutes<0)throw ArgumentError.value(actualMinutes,'actualMinutes');
    if(effort!=null&&(effort<1||effort>10))throw ArgumentError.value(effort,'effort');
    final db=await _db;
    await db.transaction((txn) async {
      final rows=await txn.query('fitness_program_sessions',where:'id=?',whereArgs:[id],limit:1);
      if(rows.isEmpty)throw StateError('Training session not found.');
      final row=rows.first;
      if(!['in_progress','paused'].contains(row['status']))throw StateError('Only an active session can be completed.');
      final completed=(at??DateTime.now()).toIso8601String();
      await txn.update('fitness_program_sessions',{
        'status':'completed','completed_at':completed,
        'actual_duration_minutes':actualMinutes,'effort':effort,'notes':notes,
      },where:'id=?',whereArgs:[id]);
      await txn.insert('workouts',{
        'date':_date(at??DateTime.now()),'activity':_activityFor(row['session_key'] as String),
        'duration_minutes':actualMinutes,'notes':notes,'rounds':null,'intensity':effort,
        'fitness_session_id':id,
      });
    });
  }

  Future<List<Map<String,Object?>>> history({int limit=100}) async =>
    (await _db).query('fitness_program_sessions',orderBy:'planned_date DESC,id DESC',limit:limit);

  Future<List<Map<String,Object?>>> exerciseResults(int sessionId) async =>
    (await _db).query('fitness_exercise_logs',where:'session_id=?',whereArgs:[sessionId],orderBy:'sequence,id');

  static String _activityFor(String key){
    if(key.contains('combat')||key.contains('shadow')||key.contains('footwork'))return 'Self-defence';
    if(key.contains('recovery')||key.contains('mobility'))return 'Mobility';
    return 'Strength';
  }
  static String _date(DateTime d)=>'${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
}
