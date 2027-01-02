import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';

class FitnessProgressRepository {
  static const measurementKeys = ['body_weight', 'waist'];
  static const benchmarkKeys = ['pushups_max','plank_seconds','squat_60s_reps','combat_rounds'];
  static String dateKey(DateTime d) => '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  static String weekStart(DateTime d) {
    final monday=DateTime(d.year,d.month,d.day).subtract(Duration(days:d.weekday-1));
    return dateKey(monday);
  }
  static String? validateMeasurement(String key,double? v) {
    if(v==null||!v.isFinite)return 'Enter a valid number.';
    if(key=='body_weight'&&(v<25||v>350))return 'Enter a body weight between 25 and 350 kg.';
    if(key=='waist'&&(v<30||v>250))return 'Enter a waist measurement between 30 and 250 cm.';
    if(!measurementKeys.contains(key))return 'Unknown measurement type.';
    return null;
  }
  static String? validateBenchmark(String key,int? v) {
    if(v==null||v<=0)return 'Enter a positive whole number.';
    final max=switch(key){'pushups_max'=>300,'plank_seconds'=>3600,'squat_60s_reps'=>300,'combat_rounds'=>30,_=>0};
    if(max==0)return 'Unknown benchmark.';
    return v>max?'The maximum accepted value is ${max}.':null;
  }
  Future<Database> get _db=>AppDatabase.instance.database;
  Future<List<Map<String,Object?>>> measurements() async => (await _db).query('fitness_measurements',orderBy:'recorded_date DESC,id DESC');
  Future<List<Map<String,Object?>>> benchmarks() async => (await _db).query('fitness_benchmarks',orderBy:'recorded_date DESC,id DESC');

  Future<void> saveMeasurement({int? id,required String key,required DateTime date,required double value,required String notes}) async {
    final error=validateMeasurement(key,value);if(error!=null)throw ArgumentError(error);
    final db=await _db;final day=dateKey(date);final week=weekStart(date);
    if(key=='body_weight'){
      final duplicate=await db.query('fitness_measurements',columns:['id'],where:"measurement_key='body_weight' AND week_start=? AND (? IS NULL OR id<>?)",whereArgs:[week,id,id],limit:1);
      if(duplicate.isNotEmpty)throw StateError('A weight entry already exists for that week. Edit the existing entry.');
    } else if(id==null) {
      final duplicate=await db.query('fitness_measurements',columns:['id'],where:'measurement_key=? AND recorded_date=?',whereArgs:[key,day],limit:1);
      if(duplicate.isNotEmpty)throw StateError('A measurement already exists for that date. Edit the existing entry.');
    }
    final values=<String,Object?>{'measurement_key':key,'recorded_date':day,'week_start':week,'value':value,'unit':key=='body_weight'?'kg':'cm','notes':notes};
    if(id==null){await db.insert('fitness_measurements',values);}else{
      final found=await db.query('fitness_measurements',columns:['id'],where:'id=?',whereArgs:[id],limit:1);
      if(found.isEmpty)throw StateError('Measurement record not found.');
      await db.update('fitness_measurements',values,where:'id=?',whereArgs:[id]);
    }
  }
  Future<void> deleteMeasurement(int id) async => (await _db).delete('fitness_measurements',where:'id=?',whereArgs:[id]);

  Future<void> saveBenchmark({int? id,required String key,required DateTime date,required int value,required String notes}) async {
    final error=validateBenchmark(key,value);if(error!=null)throw ArgumentError(error);
    final db=await _db;final day=dateKey(date);
    final unit=key=='plank_seconds'?'seconds':key=='combat_rounds'?'rounds':'reps';
    final values=<String,Object?>{'metric_key':key,'recorded_date':day,'value':value,'unit':unit,'source':'retest','notes':notes};
    if(id==null){
      final duplicate=await db.query('fitness_benchmarks',columns:['id'],where:'metric_key=? AND recorded_date=?',whereArgs:[key,day],limit:1);
      if(duplicate.isNotEmpty)throw StateError('A result already exists for this benchmark on that date. Edit it instead.');
      await db.insert('fitness_benchmarks',values);
    }else{
      final found=await db.query('fitness_benchmarks',columns:['id'],where:'id=?',whereArgs:[id],limit:1);
      if(found.isEmpty)throw StateError('Benchmark record not found.');
      await db.update('fitness_benchmarks',values,where:'id=?',whereArgs:[id]);
    }
  }
  Future<void> deleteBenchmark(int id) async => (await _db).delete('fitness_benchmarks',where:'id=?',whereArgs:[id]);
}