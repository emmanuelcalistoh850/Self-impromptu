/// Versioned no-equipment 12-week training plan. Targets are not results.
class ExercisePrescription {
  final String exerciseKey, name, coachingCue;
  final int sets, restSeconds;
  final int? reps, repsPerSide, holdSeconds, durationSeconds;
  const ExercisePrescription({required this.exerciseKey,required this.name,required this.sets,
    required this.restSeconds,required this.coachingCue,this.reps,this.repsPerSide,
    this.holdSeconds,this.durationSeconds});
  String get targetLabel {
    if(holdSeconds!=null)return sets.toString()+' × '+holdSeconds.toString()+'s hold';
    if(durationSeconds!=null)return sets.toString()+' × '+durationSeconds.toString()+'s';
    if(repsPerSide!=null)return sets.toString()+' × '+repsPerSide.toString()+' each side';
    return sets.toString()+' × '+(reps??0).toString()+' reps';
  }
}
class TrainingSessionDefinition {
  final String key,title,focus,duration,safetyNote;
  final List<ExercisePrescription> exercises;
  const TrainingSessionDefinition({required this.key,required this.title,required this.focus,
    required this.duration,required this.safetyNote,required this.exercises});
}
class TrainingPhase {
  final String name,objective;
  final int firstWeek,lastWeek;
  const TrainingPhase(this.name,this.firstWeek,this.lastWeek,this.objective);
}
class TrainingProgram {
  static const key='greek_athlete_no_equipment';
  static const version=1,totalWeeks=12;
  static const phases=[
    TrainingPhase('Foundation',1,4,'Technique, consistency and basic strength.'),
    TrainingPhase('Development',5,8,'Gradually increase useful volume and controlled holds.'),
    TrainingPhase('Intensification',9,12,'Improve exercise quality and difficulty without losing form.'),
  ];
  static TrainingPhase phaseForWeek(int week){
    if(week<1||week>12)throw RangeError.range(week,1,12,'week');
    return phases.firstWhere((p)=>week>=p.firstWeek&&week<=p.lastWeek);
  }
  static int _phase(int w)=>w<=4?0:(w<=8?1:2);
  static int _v(int w,int a,int b,int c)=>[a,b,c][_phase(w)];
  static TrainingSessionDefinition sessionFor(int week,int weekday){
    phaseForWeek(week);
    if(weekday<1||weekday>7)throw RangeError.range(weekday,1,7,'weekday');
    switch(weekday){
      case 1:return _upper(week);
      case 2:return _isometric(week);
      case 3:return _combat(week);
      case 4:return _recovery();
      case 5:return _fullBody(week);
      case 6:return _combatEndurance(week);
      default:return const TrainingSessionDefinition(key:'rest',title:'Complete rest',
        focus:'Allow the body to recover.',duration:'Rest day',
        safetyNote:'No structured workout is scheduled.',exercises:[]);
    }
  }
  static TrainingSessionDefinition _upper(int w){
    final sets=_v(w,3,4,4);
    return TrainingSessionDefinition(key:'upper_body',title:'Upper body & shoulders',
      focus:'Chest, shoulders, triceps and upper-back control.',duration:'30–40 min',
      safetyNote:'Keep 2–3 clean repetitions in reserve. Stop when form breaks.',
      exercises:[
        ExercisePrescription(exerciseKey:'push_up',name:'Standard push-ups',sets:sets,
          reps:_v(w,10,12,12),restSeconds:90,coachingCue:'Keep head, hips and heels aligned.'),
        ExercisePrescription(exerciseKey:'pike_push_up',name:'Pike push-ups',sets:3,
          reps:_v(w,6,8,8),restSeconds:90,coachingCue:'Raise hips; lower head under control.'),
        ExercisePrescription(exerciseKey:'close_grip_push_up',name:'Close-grip push-ups',sets:2,
          reps:_v(w,6,8,8),restSeconds:75,coachingCue:'Hands under shoulders; elbows track back.'),
        ExercisePrescription(exerciseKey:'prone_ytw',name:'Prone Y-T-W raises',sets:2,
          reps:8,restSeconds:45,coachingCue:'Lift arms gently into Y, T and W positions.'),
        ExercisePrescription(exerciseKey:'shoulder_tap',name:'Shoulder taps',sets:2,
          repsPerSide:10,restSeconds:45,coachingCue:'Minimize hip rotation in a stable plank.'),
      ]);
  }
  static TrainingSessionDefinition _isometric(int w){
    final hold=_v(w,30,40,50);
    return TrainingSessionDefinition(key:'isometric_core',title:'Isometric strength & core',
      focus:'Trunk stability, shoulder control and lower-body endurance.',duration:'25–35 min',
      safetyNote:'Breathe continuously; end holds when posture deteriorates.',
      exercises:[
        ExercisePrescription(exerciseKey:'forearm_plank',name:'Forearm plank',sets:3,
          holdSeconds:hold,restSeconds:45,coachingCue:'Brace gently and keep trunk aligned.'),
        ExercisePrescription(exerciseKey:'side_plank',name:'Side plank',sets:2,
          holdSeconds:_v(w,20,30,40),restSeconds:30,coachingCue:'Stack shoulder over elbow; bend knees to regress.'),
        ExercisePrescription(exerciseKey:'wall_sit',name:'Wall sit',sets:3,
          holdSeconds:hold,restSeconds:60,coachingCue:'Use a comfortable knee angle.'),
        ExercisePrescription(exerciseKey:'glute_bridge_hold',name:'Glute bridge hold',sets:3,
          holdSeconds:hold,restSeconds:45,coachingCue:'Squeeze glutes without arching the back.'),
        ExercisePrescription(exerciseKey:'hollow_hold',name:'Hollow-body hold',sets:2,
          holdSeconds:_v(w,15,20,25),restSeconds:45,coachingCue:'Keep lower back gently grounded.'),
      ]);
  }
  static TrainingSessionDefinition _combat(int w){
    return TrainingSessionDefinition(key:'combat_movement',title:'Combat movement & conditioning',
      focus:'Coordination, balance, footwork and controlled shadowboxing.',duration:'20–30 min',
      safetyNote:'Solo conditioning is not supervised martial-arts training. No contact or full-force strikes.',
      exercises:[
        ExercisePrescription(exerciseKey:'stance_guard',name:'Stance and guard practice',sets:2,
          durationSeconds:60,restSeconds:30,coachingCue:'Stay balanced and relaxed.'),
        ExercisePrescription(exerciseKey:'shadowboxing',name:'Light shadowboxing',sets:_v(w,2,3,4),
          durationSeconds:120,restSeconds:60,coachingCue:'Move smoothly; return hands to guard.'),
        ExercisePrescription(exerciseKey:'forward_backward_footwork',name:'Forward/backward footwork',sets:3,
          durationSeconds:60,restSeconds:30,coachingCue:'Take short steps; do not cross feet.'),
        ExercisePrescription(exerciseKey:'lateral_footwork',name:'Lateral movement',sets:2,
          durationSeconds:60,restSeconds:30,coachingCue:'Use a clear, obstacle-free area.'),
        ExercisePrescription(exerciseKey:'defensive_step_back',name:'Defensive step-backs',sets:2,
          durationSeconds:60,restSeconds:30,coachingCue:'Create distance and move away.'),
      ]);
  }
  static TrainingSessionDefinition _recovery(){
    return const TrainingSessionDefinition(
    key:'recovery_mobility',title:'Recovery & mobility',
    focus:'Restore comfortable movement and support recovery.',duration:'15–25 min',
    safetyNote:'Stretch gently; never force range or push through pain.',
    exercises:[
      ExercisePrescription(exerciseKey:'easy_walk',name:'Easy walk',sets:1,durationSeconds:600,restSeconds:0,coachingCue:'Walk at an easy conversational pace.'),
      ExercisePrescription(exerciseKey:'hip_flexor_mobility',name:'Hip-flexor stretch',sets:2,holdSeconds:30,restSeconds:15,coachingCue:'Keep pelvis neutral.'),
      ExercisePrescription(exerciseKey:'chest_mobility',name:'Chest stretch',sets:2,holdSeconds:30,restSeconds:15,coachingCue:'Keep shoulders relaxed.'),
      ExercisePrescription(exerciseKey:'hamstring_mobility',name:'Hamstring stretch',sets:2,holdSeconds:30,restSeconds:15,coachingCue:'Hinge at hips; do not bounce.'),
      ExercisePrescription(exerciseKey:'calf_mobility',name:'Calf stretch',sets:2,holdSeconds:30,restSeconds:15,coachingCue:'Keep heel grounded as comfortable.'),
    ]);
  }
  }
  static TrainingSessionDefinition _fullBody(int w){
    final sets=_v(w,3,4,4);
    return TrainingSessionDefinition(key:'full_body',title:'Full-body strength',
      focus:'Legs, glutes, pushing strength and conditioning.',duration:'30–40 min',
      safetyNote:'Use controlled range; reduce reps if technique degrades.',
      exercises:[
        ExercisePrescription(exerciseKey:'bodyweight_squat',name:'Bodyweight squats',sets:sets,reps:_v(w,15,15,18),restSeconds:60,coachingCue:'Keep feet planted and knees tracking with toes.'),
        ExercisePrescription(exerciseKey:'reverse_lunge',name:'Reverse lunges',sets:3,repsPerSide:_v(w,10,10,12),restSeconds:60,coachingCue:'Step back under control.'),
        ExercisePrescription(exerciseKey:'glute_bridge',name:'Glute bridges',sets:3,reps:15,restSeconds:45,coachingCue:'Squeeze glutes without arching back.'),
        ExercisePrescription(exerciseKey:'push_up',name:'Push-ups',sets:3,reps:_v(w,8,10,12),restSeconds:90,coachingCue:'Stop before form breaks.'),
        ExercisePrescription(exerciseKey:'mountain_climber',name:'Mountain climbers',sets:3,reps:_v(w,20,24,30),restSeconds:45,coachingCue:'Move steadily; keep trunk stable.'),
        ExercisePrescription(exerciseKey:'calf_raise',name:'Calf raises',sets:3,reps:20,restSeconds:45,coachingCue:'Rise and lower slowly.'),
      ]);
  }
  static TrainingSessionDefinition _combatEndurance(int w)=>TrainingSessionDefinition(
    key:'combat_endurance',title:'Combat conditioning & endurance',
    focus:'Footwork, aerobic conditioning and controlled movement.',duration:'20–30 min',
    safetyNote:'Keep space clear; stop if dizzy or unusually breathless.',
    exercises:[
      ExercisePrescription(exerciseKey:'shadowboxing',name:'Light shadowboxing',sets:_v(w,2,3,4),durationSeconds:120,restSeconds:60,coachingCue:'Keep effort moderate and technique relaxed.'),
      ExercisePrescription(exerciseKey:'defensive_footwork',name:'Defensive footwork',sets:3,durationSeconds:60,restSeconds:30,coachingCue:'Move away toward a clear exit.'),
      ExercisePrescription(exerciseKey:'controlled_knee_raise',name:'Controlled knee raises',sets:3,repsPerSide:12,restSeconds:45,coachingCue:'Lift and lower without swinging.'),
      ExercisePrescription(exerciseKey:'squat_to_stand',name:'Squat-to-stand',sets:3,reps:12,restSeconds:45,coachingCue:'Use a comfortable range.'),
    ]);
  }
}
