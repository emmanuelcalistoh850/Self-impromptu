import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/fitness/exercise_library.dart';
import 'package:self_impromptu/features/fitness/training_program.dart';

void main(){
 group('12-week programme',(){
  test('maps phase boundaries',(){
   expect(TrainingProgram.phaseForWeek(1).name,'Foundation');
   expect(TrainingProgram.phaseForWeek(4).name,'Foundation');
   expect(TrainingProgram.phaseForWeek(5).name,'Development');
   expect(TrainingProgram.phaseForWeek(8).name,'Development');
   expect(TrainingProgram.phaseForWeek(9).name,'Intensification');
   expect(TrainingProgram.phaseForWeek(12).name,'Intensification');
  });
  test('rejects invalid week and weekday',(){
   expect(()=>TrainingProgram.phaseForWeek(0),throwsRangeError);
   expect(()=>TrainingProgram.phaseForWeek(13),throwsRangeError);
   expect(()=>TrainingProgram.sessionFor(1,0),throwsRangeError);
   expect(()=>TrainingProgram.sessionFor(1,8),throwsRangeError);
  });
  test('weekly schedule has six activities and a rest day',(){
   expect([for(var d=1;d<=7;d++)TrainingProgram.sessionFor(1,d).key],
    ['upper_body','isometric_core','combat_movement','recovery_mobility','full_body','combat_endurance','rest']);
   expect(TrainingProgram.sessionFor(1,7).exercises,isEmpty);
  });
  test('prescriptions increase between phases',(){
   final a=TrainingProgram.sessionFor(1,1).exercises.first;
   final b=TrainingProgram.sessionFor(5,1).exercises.first;
   expect(b.sets,greaterThan(a.sets));
   expect(b.reps!,greaterThanOrEqualTo(a.reps!));
  });
  test('every scheduled exercise has a no-equipment guide',(){
   for(var w=1;w<=12;w++){for(var d=1;d<=7;d++){
    for(final e in TrainingProgram.sessionFor(w,d).exercises){
     expect(ExerciseLibrary.find(e.exerciseKey),isNotNull,reason:e.exerciseKey);
     expect(ExerciseLibrary.find(e.exerciseKey)!.equipment,'None');
    }
   }}
  });
  test('no hanging exercise is prescribed',(){
   final keys=<String>[];
   for(var w=1;w<=12;w++){
    for(var d=1;d<=7;d++){
     keys.addAll(TrainingProgram.sessionFor(w,d).exercises.map((e)=>e.exerciseKey));
    }
   }
   expect(keys, isNot(contains('dead_hang')));
  });
 });
}
