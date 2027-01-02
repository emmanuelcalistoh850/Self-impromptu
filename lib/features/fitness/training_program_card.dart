import 'package:flutter/material.dart';
import 'exercise_library.dart';
import 'movement_guide.dart';
import 'training_program.dart';
import 'fitness_session_runner.dart';

/// Read-only programme preview. Session execution and enrolment persistence are
/// delivered in the next wave; this widget never marks work as completed.
class TrainingProgramCard extends StatefulWidget {
  const TrainingProgramCard({super.key});
  @override
  State<TrainingProgramCard> createState()=>_TrainingProgramCardState();
}
class _TrainingProgramCardState extends State<TrainingProgramCard>{
  int selectedWeek=1;
  @override
  Widget build(BuildContext context){
    final phase=TrainingProgram.phaseForWeek(selectedWeek);
    final today=TrainingProgram.sessionFor(selectedWeek,DateTime.now().weekday);
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[
            const Icon(Icons.calendar_month_rounded),
            const SizedBox(width:8),
            Expanded(child:Text('12-week training programme',
              style:Theme.of(context).textTheme.titleMedium)),
            DropdownButton<int>(
              value:selectedWeek,
              underline:const SizedBox.shrink(),
              items:[for(var w=1;w<=12;w++)DropdownMenuItem(value:w,child:Text('Week $w'))],
              onChanged:(v){if(v!=null)setState(()=>selectedWeek=v);},
            ),
          ]),
          Text(phase.name,style:Theme.of(context).textTheme.titleSmall?.copyWith(
            color:Theme.of(context).colorScheme.primary,fontWeight:FontWeight.w700)),
          const SizedBox(height:4),
          Text(phase.objective,style:Theme.of(context).textTheme.bodySmall),
          const SizedBox(height:10),
          LinearProgressIndicator(value:selectedWeek/12),
          const SizedBox(height:5),
          Text('Programme preview · Week $selectedWeek of 12',
            style:Theme.of(context).textTheme.labelSmall),
        ],
      ))),
      Card(child:ExpansionTile(
        initiallyExpanded:true,
        leading:const Icon(Icons.today_outlined),
        title:Text('Today: ${today.title}'),
        subtitle:Text('${today.duration} · ${today.focus}'),
        children:[
          if(today.exercises.isEmpty)
            const ListTile(title:Text('Rest day'),subtitle:Text('No structured session today.')),
          for(final item in today.exercises)
            ListTile(
              dense:true,
              title:Text(item.name),
              subtitle:Text('${item.targetLabel} · Rest ${item.restSeconds}s\n${item.coachingCue}'),
              isThreeLine:true,
              trailing:IconButton(
                tooltip:'Exercise instructions',
                icon:const Icon(Icons.info_outline),
                onPressed:()=>_showGuide(context,item.exerciseKey),
              ),
            ),
          Padding(padding:const EdgeInsets.fromLTRB(16,0,16,14),
            child:Text(today.safetyNote,style:Theme.of(context).textTheme.bodySmall)),
          if(today.exercises.isNotEmpty)
            Padding(padding:const EdgeInsets.fromLTRB(16,0,16,14),
              child:FilledButton.icon(
                onPressed:()=>_openSession(context,today),
                icon:const Icon(Icons.play_arrow_rounded),
                label:const Text('Start today’s workout'),
              )),
        ],
      )),
      const Card(child: ExpansionTile(
        leading: Icon(Icons.shield_outlined),
        title: Text('Safe movement and personal safety'),
        children: [
          ListTile(title: Text('Solo practice'),
            subtitle: Text('Use clear space, controlled movement and light effort. '
              'Avoid contact and full-force strikes.')),
          ListTile(title: Text('Awareness and escape'),
            subtitle: Text('Notice exits, maintain distance, set clear boundaries and '
              'leave when possible. Seek help from trusted people or emergency services.')),
          ListTile(title: Text('Supervised learning'),
            subtitle: Text('Solo conditioning is not a substitute for qualified, '
              'supervised instruction. Stop if you feel pain or dizziness.')),
        ],
      )),
      Card(child:ExpansionTile(
        leading:const Icon(Icons.view_week_outlined),
        title:const Text('View all seven training days'),
        children:[for(var day=1;day<=7;day++)
          ExpansionTile(
            tilePadding:const EdgeInsets.symmetric(horizontal:16),
            title:Text(const ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][day-1]),
            subtitle:Text(TrainingProgram.sessionFor(selectedWeek,day).title),
            children:[
              for(final item in TrainingProgram.sessionFor(selectedWeek,day).exercises)
                ListTile(dense:true,title:Text(item.name),
                  subtitle:Text('${item.targetLabel} · Rest ${item.restSeconds}s'),
                  trailing:IconButton(icon:const Icon(Icons.info_outline),
                    tooltip:'Exercise instructions',
                    onPressed:()=>_showGuide(context,item.exerciseKey))),
              if(TrainingProgram.sessionFor(selectedWeek,day).exercises.isEmpty)
                const ListTile(title:Text('Rest and recovery')),
            ],
          )],
      )),
    ]);
  }

  Future<void> _openSession(BuildContext context,TrainingSessionDefinition session)async{
    await showModalBottomSheet<bool>(
      context:context,isScrollControlled:true,useSafeArea:true,
      builder:(_)=>FractionallySizedBox(heightFactor:0.92,
        child:FitnessSessionRunner(definition:session,week:selectedWeek)),
    );
  }
  void _showGuide(BuildContext context,String key){
    final guide=ExerciseLibrary.find(key);
    if(guide==null)return;
    showModalBottomSheet<void>(context:context,isScrollControlled:true,
      builder:(context)=>SafeArea(child:SingleChildScrollView(
        padding:const EdgeInsets.fromLTRB(20,16,20,28),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Text(guide.name,style:Theme.of(context).textTheme.titleLarge),
          const SizedBox(height:4),
          Text('${guide.category} · Equipment: ${guide.equipment}',
            style:Theme.of(context).textTheme.labelMedium),
          const SizedBox(height:14),
          MovementGuide(exerciseKey: key),
          _section(context,'Setup',guide.setup),
          _section(context,'Technique',guide.form),
          _section(context,'Common mistake',guide.commonMistake),
          _section(context,'Easier option',guide.regression),
          _section(context,'Progression',guide.progression),
          _section(context,'Safety',guide.safety),
        ]),
      )));
  }
  Widget _section(BuildContext context,String title,String body)=>Padding(
    padding:const EdgeInsets.only(bottom:12),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:Theme.of(context).textTheme.titleSmall),
      const SizedBox(height:3),
      Text(body,style:Theme.of(context).textTheme.bodyMedium),
    ]));
}
