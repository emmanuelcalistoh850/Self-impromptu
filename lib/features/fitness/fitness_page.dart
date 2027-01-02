import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/widgets/app_widgets.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import 'training_program_card.dart';
import 'fitness_progress_card.dart';
import 'fitness_progress_dashboard.dart';
import 'recovery_guide.dart';

String dayKey(DateTime d) => '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';

class FitnessPage extends StatefulWidget {
  const FitnessPage({super.key});
  @override
  State<FitnessPage> createState() => _FitnessPageState();
}

class _FitnessPageState extends State<FitnessPage> {
  static const defaultPlan = [
    'Full-body strength', 'Self-defence class', 'Cardio and mobility',
    'Full-body strength', 'Self-defence class', 'Endurance and flexibility', 'Recovery / rest'
  ];
  static const weekdays=['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
  static const activities = ['Strength','Cardio','Self-defence','Mobility','Walking','Other'];

  late Future<List<Map<String,Object?>>> logs;
  late Future<List<Map<String,Object?>>> sleepLogs;
  List<String> plan=List<String>.from(defaultPlan);
  DateTime selected = DateTime.now();

  @override
  void initState() {
    super.initState();
    logs = load();
    sleepLogs = loadSleep();
    loadPlan();
  }

  Future<List<Map<String,Object?>>> load() async =>
    (await AppDatabase.instance.database).query('workouts', orderBy:'date DESC, id DESC');

  Future<List<Map<String,Object?>>> loadSleep() async =>
    (await AppDatabase.instance.database).query('sleep_logs',orderBy:'end_at DESC',limit:30);

  Future<void> loadPlan() async {
    try{
      final db=await AppDatabase.instance.database;
      final rows=await db.query('settings',columns:['value'],where:'key=?',whereArgs:['weekly_fitness_plan'],limit:1);
      if(rows.isEmpty)return;
      final decoded=jsonDecode(rows.first['value'] as String);
      if(decoded is List&&decoded.length==7&&decoded.every((v)=>v is String)){
        if(mounted)setState(()=>plan=decoded.cast<String>());
      }
    }catch(e){
      debugPrint('Weekly fitness plan could not be loaded: $e');
    }
  }

  void refresh() {
    if(mounted)setState(() { logs=load(); sleepLogs=loadSleep(); });
  }

  String durationLabel(int minutes) {
    final h=minutes~/60, m=minutes%60;
    return h==0?'$m min':'${h}h ${m}m';
  }

  void error(Object e) {
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save: $e')));
  }

  Future<void> editPlan() async {
    final controllers=plan.map((value)=>TextEditingController(text:value)).toList();
    final key=GlobalKey<FormState>();
    final result=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Edit weekly programme'),
      content:SingleChildScrollView(child:Form(key:key,child:Column(
        mainAxisSize:MainAxisSize.min,
        children:[
          for(var i=0;i<7;i++)Padding(
            padding:const EdgeInsets.only(bottom:8),
            child:TextFormField(
              controller:controllers[i],
              decoration:InputDecoration(labelText:weekdays[i]),
              validator:(v)=>(v??'').trim().isEmpty?'Enter an activity or Rest':null,
            ),
          ),
        ],
      ))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save programme')),
      ],
    ));
    if(result==true){
      final next=controllers.map((c)=>c.text.trim()).toList();
      try{
        final db=await AppDatabase.instance.database;
        await db.insert('settings',{'key':'weekly_fitness_plan','value':jsonEncode(next)},conflictAlgorithm:ConflictAlgorithm.replace);
        if(mounted)setState(()=>plan=next);
      }catch(e){error(e);}
    }
    for(final controller in controllers){controller.dispose();}
  }

  String? _optionalInteger(String value,int min,int max) {
    if(value.trim().isEmpty)return null;
    final n=int.tryParse(value.trim());
    if(n==null||n<min||n>max)return 'Enter a value from $min to $max';
    return null;
  }

  Future<void> addWorkout({Map<String,Object?>? existing}) async {
    String activity = existing?['activity'] as String? ?? activities.first;
    String minutes = '${existing?['duration_minutes'] ?? 30}';
    String notes = existing?['notes'] as String? ?? '';
    String sets=existing?['sets']?.toString()??'';
    String reps=existing?['reps']?.toString()??'';
    String rounds=existing?['rounds']?.toString()??'';
    String intensity=existing?['intensity']?.toString()??'';
    DateTime date = existing == null ? selected : DateTime.parse(existing['date'] as String);
    final key = GlobalKey<FormState>();

    final result = await showDialog<bool>(context:context, builder:(ctx) =>
      StatefulBuilder(builder:(ctx, update) => AlertDialog(
        title:Text(existing==null?'Log workout':'Edit workout'),
        content:SingleChildScrollView(child:Form(key:key, child:Column(mainAxisSize:MainAxisSize.min, children:[
          DropdownButtonFormField<String>(
            initialValue:activity,
            items:[for(final a in activities) DropdownMenuItem(value:a,child:Text(a))],
            onChanged:(v) => update(() => activity=v!),
            decoration:const InputDecoration(labelText:'Activity'),
          ),
          TextFormField(
            initialValue:minutes,
            keyboardType:TextInputType.number,
            decoration:const InputDecoration(labelText:'Minutes'),
            validator:(v) { final n=int.tryParse(v??''); return n==null || n<1 || n>1440 ? 'Enter 1–1440 minutes' : null; },
            onChanged:(v)=>minutes=v,
          ),
          Text('Training volume (optional)',style:Theme.of(ctx).textTheme.titleSmall),
          Row(children:[
            Expanded(child:TextFormField(initialValue:sets,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Sets'),onChanged:(v)=>sets=v,validator:(v)=>_optionalInteger(v??'',1,100))),
            const SizedBox(width:8),
            Expanded(child:TextFormField(initialValue:reps,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Reps'),onChanged:(v)=>reps=v,validator:(v)=>_optionalInteger(v??'',1,1000))),
            const SizedBox(width:8),
            Expanded(child:TextFormField(initialValue:rounds,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Rounds'),onChanged:(v)=>rounds=v,validator:(v)=>_optionalInteger(v??'',1,100))),
          ]),
          TextFormField(
            initialValue:intensity,
            keyboardType:TextInputType.number,
            decoration:const InputDecoration(labelText:'Intensity (1–10, optional)'),
            onChanged:(v)=>intensity=v,
            validator:(v)=>_optionalInteger(v??'',1,10),
          ),
          TextButton(
            onPressed:() async {
              final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2000),lastDate:DateTime.now());
              if(d!=null&&ctx.mounted)update(()=>date=d);
            },
            child:Text('Workout date: ${dayKey(date)}'),
          ),
          TextFormField(
            initialValue:notes,
            maxLines:2,
            decoration:const InputDecoration(labelText:'Notes (optional)'),
            onChanged:(v)=>notes=v,
          ),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:(){if(key.currentState!.validate()) Navigator.pop(ctx,true);},child:const Text('Save')),
        ],
      )));

    if(result!=true)return;
    try {
      final db=await AppDatabase.instance.database;
      final values=<String,Object?>{
        'date':dayKey(date),
        'activity':activity,
        'duration_minutes':int.parse(minutes),
        'sets':sets.trim().isEmpty?null:int.parse(sets),
        'reps':reps.trim().isEmpty?null:int.parse(reps),
        'rounds':rounds.trim().isEmpty?null:int.parse(rounds),
        'intensity':intensity.trim().isEmpty?null:int.parse(intensity),
        'notes':notes.trim(),
      };
      if(existing==null){await db.insert('workouts',values);}
      else{await db.update('workouts',values,where:'id=?',whereArgs:[existing['id']]);}
      refresh();
    }catch(e){error(e);}
  }

  Future<void> deleteWorkout(int id) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Delete workout?'),
      content:const Text('This removes the workout record from your history.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete')),
      ],
    ));
    if(ok!=true)return;
    try{await (await AppDatabase.instance.database).delete('workouts',where:'id=?',whereArgs:[id]);refresh();}
    catch(e){error(e);}
  }

  Future<void> editSleep({Map<String,Object?>? existing}) async {
    final now=DateTime.now();
    DateTime start=existing==null?now.subtract(const Duration(hours:8)):DateTime.parse(existing['start_at'] as String);
    DateTime end=existing==null?now:DateTime.parse(existing['end_at'] as String);
    int? quality=(existing?['quality'] as num?)?.toInt();
    final notes=TextEditingController(text:existing?['notes'] as String? ?? '');
    final result=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:Text(existing==null?'Log sleep':'Edit sleep record'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final isStart in [true,false])TextButton(
          onPressed:()async{
            final current=isStart?start:end;
            final d=await showDatePicker(context:ctx,initialDate:current,firstDate:DateTime(2000),lastDate:DateTime.now());
            if(d==null||!ctx.mounted)return;
            final t=await showTimePicker(context:ctx,initialTime:TimeOfDay.fromDateTime(current));
            if(t==null)return;
            update((){
              final v=DateTime(d.year,d.month,d.day,t.hour,t.minute);
              if(isStart)start=v;else end=v;
            });
          },
          child:Text('${isStart?'Start':'End'}: ${dayKey(isStart?start:end)} ${TimeOfDay.fromDateTime(isStart?start:end).format(ctx)}'),
        ),
        Text(durationLabel(end.difference(start).inMinutes)),
        const SizedBox(height:10),
        const Align(alignment:Alignment.centerLeft,child:Text('Sleep quality (1 = poor, 5 = excellent)')),
        Wrap(spacing:4,children:[
          for(var i=1;i<=5;i++)ChoiceChip(label:Text('$i'),selected:quality==i,onSelected:(v)=>update(()=>quality=v?i:null)),
          if(quality!=null)TextButton(onPressed:()=>update(()=>quality=null),child:const Text('Clear')),
        ]),
        TextField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Notes (optional)')),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(
          onPressed:end.isAfter(start)&&!end.isAfter(DateTime.now())?()=>Navigator.pop(ctx,true):null,
          child:const Text('Save'),
        ),
      ],
    )));
    final notesValue=notes.text.trim();
    notes.dispose();
    if(result!=true)return;
    try{
      final db=await AppDatabase.instance.database;
      final values={'start_at':start.toIso8601String(),'end_at':end.toIso8601String(),'quality':quality,'notes':notesValue};
      if(existing==null){await db.insert('sleep_logs',values);}
      else{await db.update('sleep_logs',values,where:'id=?',whereArgs:[existing['id']]);}
      refresh();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Sleep record saved')));
    }catch(e){error(e);}
  }

  Future<void> deleteSleep(int id) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Delete sleep record?'),
      content:const Text('This removes the record from your recovery history.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete')),
      ],
    ));
    if(ok!=true)return;
    try{await (await AppDatabase.instance.database).delete('sleep_logs',where:'id=?',whereArgs:[id]);refresh();}
    catch(e){error(e);}
  }

  Widget _sleepHistory(List<Map<String,Object?>> entries) {
    final now = DateTime.now();
    final valid = entries.where((r) {
      final a = DateTime.tryParse(r['start_at'] as String? ?? '');
      final b = DateTime.tryParse(r['end_at'] as String? ?? '');
      return a != null && b != null && b.isAfter(a);
    }).toList();
    final seven = valid.where((r) => DateTime.parse(r['end_at'] as String)
        .isAfter(now.subtract(const Duration(days: 7)))).toList();
    final average30 = valid.isEmpty
        ? 0
        : valid.fold<int>(0, (sum, r) => sum +
            DateTime.parse(r['end_at'] as String)
                .difference(DateTime.parse(r['start_at'] as String))
                .inMinutes) ~/ valid.length;
    final average7 = seven.isEmpty
        ? 0
        : seven.fold<int>(0, (sum, r) => sum +
            DateTime.parse(r['end_at'] as String)
                .difference(DateTime.parse(r['start_at'] as String))
                .inMinutes) ~/ seven.length;
    final rated = seven.where((r) => r['quality'] != null).toList();
    final quality = rated.isEmpty
        ? 0.0
        : rated.fold<int>(0, (sum, r) => sum + (r['quality'] as num).toInt()) /
            rated.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: AppMetricCard(
                label: '7-day average',
                value: average7 == 0 ? '—' : durationLabel(average7),
                icon: Icons.nights_stay_outlined,
                accent: Theme.of(context).colorScheme.tertiary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppMetricCard(
                label: 'Average per record',
                value: average30 == 0 ? '—' : durationLabel(average30),
                icon: Icons.bedtime_outlined,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(3, 4, 3, 9),
          child: Text(
            rated.isEmpty
                ? 'No sleep-quality ratings in the last 7 days.'
                : 'Average quality: ${quality.toStringAsFixed(1)} / 5 from ${rated.length} rated records.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        if (valid.isEmpty)
          AppEmptyState(
            icon: Icons.bedtime_outlined,
            title: 'No sleep history yet',
            message: 'Record your sleep start and end times to build a recovery history.',
            actionLabel: 'Log sleep',
            onAction: () => editSleep(),
          ),
        for (final r in valid)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.nights_stay_outlined,
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          durationLabel(DateTime.parse(r['end_at'] as String)
                              .difference(DateTime.parse(r['start_at'] as String))
                              .inMinutes),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${DateTime.parse(r['start_at'] as String).toLocal()} → ${DateTime.parse(r['end_at'] as String).toLocal()}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 5),
                        AppStatusChip(
                          label: 'Quality: ${r['quality'] ?? 'not rated'} / 5',
                          status: r['quality'] == null ? null : 'active',
                        ),
                        if ((r['notes'] as String? ?? '').trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(r['notes'] as String,
                                style: Theme.of(context).textTheme.bodySmall),
                          ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Sleep record actions',
                    onSelected: (v) {
                      if (v == 'edit') editSleep(existing: r);
                      if (v == 'delete') deleteSleep(r['id'] as int);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit sleep')),
                      PopupMenuItem(value: 'delete', child: Text('Delete sleep')),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String,Object?>>>(
      future: logs,
      builder: (ctx, snapshot) {
        if (snapshot.hasError) {
          return AppErrorState(
            message: 'Fitness records could not be loaded. Your saved sessions are safe.',
            onRetry: refresh,
          );
        }
        if (!snapshot.hasData) return const AppLoadingState();
        final data = snapshot.data!;
        final today = dayKey(DateTime.now());
        final minutes = data
            .where((r) => r['date'] == today)
            .fold<int>(0, (sum, r) => sum + (r['duration_minutes'] as int));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            const TrainingProgramCard(),
            const SizedBox(height: 14),
            const FitnessProgressCard(),
            const SizedBox(height: 14),
            const FitnessProgressDashboard(),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppMetricCard(
                    label: 'Training today',
                    value: '$minutes min',
                    icon: Icons.timer_outlined,
                    accent: Theme.of(context).colorScheme.tertiary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppMetricCard(
                    label: 'Workout records',
                    value: '${data.length}',
                    icon: Icons.fitness_center_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppSectionHeader(
              title: 'This week',
              subtitle: 'Your planned focus for today',
              action: IconButton(
                tooltip: 'Edit weekly programme',
                onPressed: editPlan,
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(Icons.calendar_month_rounded,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(weekdays[DateTime.now().weekday - 1],
                              style: Theme.of(context).textTheme.labelLarge),
                          const SizedBox(height: 4),
                          Text(
                            plan[DateTime.now().weekday - 1],
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: ExpansionTile(
                leading: const Icon(Icons.view_week_outlined),
                title: const Text('View full weekly programme'),
                children: [
                  for (var i = 0; i < 7; i++)
                    ListTile(
                      dense: true,
                      title: Text(weekdays[i]),
                      subtitle: Text(plan[i]),
                      trailing: i == DateTime.now().weekday - 1
                          ? const AppStatusChip(label: 'Today', status: 'active')
                          : null,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 9,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => addWorkout(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Log workout'),
                ),
                OutlinedButton.icon(
                  onPressed: () => editSleep(),
                  icon: const Icon(Icons.bedtime_outlined),
                  label: const Text('Log sleep'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppSectionHeader(
              title: 'Workout history',
              subtitle: 'Your recent training sessions',
            ),
            const SizedBox(height: 8),
            if (data.isEmpty)
              AppEmptyState(
                icon: Icons.fitness_center_rounded,
                title: 'No workouts recorded',
                message: 'Log a training session to begin tracking duration and training volume.',
                actionLabel: 'Log workout',
                onAction: () => addWorkout(),
              ),
            for (final r in data)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r['activity'] as String,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Workout actions',
                            onSelected: (v) {
                              if (v == 'edit') addWorkout(existing: r);
                              if (v == 'delete') deleteWorkout(r['id'] as int);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit workout')),
                              PopupMenuItem(value: 'delete', child: Text('Delete workout')),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        '${r['date']} · ${r['duration_minutes']} minutes',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          if (r['sets'] != null)
                            AppStatusChip(label: '${r['sets']} sets'),
                          if (r['reps'] != null)
                            AppStatusChip(label: '${r['reps']} reps'),
                          if (r['rounds'] != null)
                            AppStatusChip(label: '${r['rounds']} rounds'),
                          if (r['intensity'] != null)
                            AppStatusChip(
                              label: 'Intensity ${r['intensity']}/10',
                              status: 'active',
                            ),
                        ],
                      ),
                      if ((r['notes'] as String? ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(r['notes'] as String,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            const AppSectionHeader(
              title: 'Sleep & recovery',
              subtitle: 'Recent sleep duration and quality',
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String,Object?>>>(
              future: sleepLogs,
              builder: (ctx, sleepSnapshot) {
                if (sleepSnapshot.hasError) {
                  return AppErrorState(
                    message: 'Sleep history could not be loaded.',
                    onRetry: refresh,
                  );
                }
                if (!sleepSnapshot.hasData) {
                  return const AppLoadingState(message: 'Loading sleep history…');
                }
                return Column(children: [
                  _sleepHistory(sleepSnapshot.data!),
                  RecoveryGuide(sleepLogs: sleepSnapshot.data!),
                ]);
              },
            ),
          ],
        );
      },
    );
  }
}
