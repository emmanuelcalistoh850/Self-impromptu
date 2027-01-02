import 'package:flutter/material.dart';
import 'fitness_session_repository.dart';
import 'training_program.dart';

class FitnessSessionRunner extends StatefulWidget {
  final TrainingSessionDefinition definition;
  final int week;
  const FitnessSessionRunner({super.key,required this.definition,required this.week});
  @override
  State<FitnessSessionRunner> createState()=>_FitnessSessionRunnerState();
}
class _FitnessSessionRunnerState extends State<FitnessSessionRunner>{
  final repository=FitnessSessionRepository();
  final Map<int,TextEditingController> sets={};
  final Map<int,TextEditingController> reps={};
  final Map<int,TextEditingController> holds={};
  int? sessionId;
  String status='planned';
  bool busy=false;
  int effort=6;
  DateTime? activeSince;
  Duration elapsed=Duration.zero;
  final notes=TextEditingController();
  @override
  void initState(){super.initState();for(var i=0;i<widget.definition.exercises.length;i++){sets[i]=TextEditingController();reps[i]=TextEditingController();holds[i]=TextEditingController();}}
  @override
  void dispose(){for(final c in sets.values){c.dispose();}for(final c in reps.values){c.dispose();}for(final c in holds.values){c.dispose();}notes.dispose();super.dispose();}
  Future<void> _run(Future<void> Function() action)async{
    if(busy)return;setState(()=>busy=true);
    try{await action();if(mounted)setState(()=>busy=false);}
    catch(e){if(mounted){setState(()=>busy=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Session error: $e')));}}
  }
  Future<void> _prepare()async{
    final enrollment=await repository.activeEnrollmentId()??await repository.createEnrollment(
      programKey:TrainingProgram.key,version:TrainingProgram.version,startDate:DateTime.now());
    final id=await repository.ensurePlannedSession(enrollmentId:enrollment,
      sessionKey:widget.definition.key,week:widget.week,weekday:DateTime.now().weekday,plannedDate:DateTime.now());
    if(mounted)setState(()=>sessionId=id);
  }
  Future<void> _start()async{
    await _run(()async{await _prepare();await repository.start(sessionId!);if(mounted)setState((){status='in_progress';activeSince=DateTime.now();});});
  }
  Future<void> _pause()async=>_run(()async{await repository.pause(sessionId!);if(mounted)setState((){elapsed+=DateTime.now().difference(activeSince!);activeSince=null;status='paused';});});
  Future<void> _resume()async=>_run(()async{await repository.resume(sessionId!);if(mounted)setState((){activeSince=DateTime.now();status='in_progress';});});
  Future<void> _saveExercise(int i)async{
    final e=widget.definition.exercises[i];
    await repository.logExercise(sessionId!,exerciseKey:e.exerciseKey,sequence:i,
      sets:int.tryParse(sets[i]!.text),reps:int.tryParse(reps[i]!.text),holdSeconds:int.tryParse(holds[i]!.text));
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('${e.name} result saved')));
  }
  Future<void> _complete()async{
    await _run(()async{
      final total=elapsed+(activeSince==null?Duration.zero:DateTime.now().difference(activeSince!));
      await repository.complete(sessionId!,actualMinutes:total.inMinutes,
        effort:effort,notes:notes.text.trim());
      if(mounted)Navigator.pop(context,true);
    });
  }
  @override
  Widget build(BuildContext context){
    final active=status=='in_progress',paused=status=='paused';
    return SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(18,14,18,24),
      child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Text(widget.definition.title,style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:4),Text('Week ${widget.week} · ${widget.definition.duration}'),
        const SizedBox(height:8),Text(widget.definition.focus),
        const SizedBox(height:12),
        if(status=='planned')FilledButton(onPressed:busy?null:_start,child:const Text('Start workout')),
        if(active||paused)Wrap(spacing:8,children:[
          if(active)OutlinedButton(onPressed:busy?null:_pause,child:const Text('Pause')),
          if(paused)FilledButton(onPressed:busy?null:_resume,child:const Text('Resume')),
        ]),
        const Divider(height:24),
        if(sessionId!=null)for(var i=0;i<widget.definition.exercises.length;i++)
          Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(widget.definition.exercises[i].name,style:Theme.of(context).textTheme.titleSmall),
            Text('Target: ${widget.definition.exercises[i].targetLabel} · Rest ${widget.definition.exercises[i].restSeconds}s'),
            const SizedBox(height:8),
            Row(children:[
              Expanded(child:TextField(controller:sets[i],keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Actual sets'))),
              const SizedBox(width:6),
              Expanded(child:TextField(controller:reps[i],keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Actual reps'))),
              const SizedBox(width:8),
              Expanded(child:TextField(controller:holds[i],keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Hold seconds'))),
            ]),
            Align(alignment:Alignment.centerRight,child:TextButton(
              onPressed:active||paused?()=>_run(()=>_saveExercise(i)):null,child:const Text('Save result'))),
          ]))),
        if(active||paused)...[
          const SizedBox(height:8),
          DropdownButtonFormField<int>(initialValue:effort,decoration:const InputDecoration(labelText:'Session effort (1–10)'),
            items:[for(var i=1;i<=10;i++)DropdownMenuItem(value:i,child:Text('$i'))],onChanged:(v){if(v!=null)setState(()=>effort=v);}),
          TextField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Session notes (optional)')),
          const SizedBox(height:12),
          FilledButton.icon(onPressed:busy?null:_complete,icon:const Icon(Icons.check),label:const Text('Complete workout')),
        ],
        if(status=='planned')TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Close without starting')),
        Padding(padding:const EdgeInsets.only(top:12),child:Text(widget.definition.safetyNote,style:Theme.of(context).textTheme.bodySmall)),
      ]))));
  }
}
