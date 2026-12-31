import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';

String dayKey(DateTime d) => '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';

class FitnessPage extends StatefulWidget {
  const FitnessPage({super.key});
  @override
  State<FitnessPage> createState() => _FitnessPageState();
}
class _FitnessPageState extends State<FitnessPage> {
  static const plan = [
    'Full-body strength', 'Self-defence class', 'Cardio and mobility',
    'Full-body strength', 'Self-defence class', 'Endurance and flexibility', 'Recovery / rest'
  ];
  static const activities = ['Strength','Cardio','Self-defence','Mobility','Walking','Other'];
  late Future<List<Map<String,Object?>>> logs;
  late Future<List<Map<String,Object?>>> sleepLogs;
  DateTime selected = DateTime.now();
  @override
  void initState() { super.initState(); logs = load(); sleepLogs = loadSleep(); }
  Future<List<Map<String,Object?>>> load() async =>
    (await AppDatabase.instance.database).query('workouts', orderBy:'date DESC, id DESC');
  Future<List<Map<String,Object?>>> loadSleep() async =>
    (await AppDatabase.instance.database).query('sleep_logs',orderBy:'end_at DESC',limit:30);
  void refresh() { if(mounted) setState(() { logs=load(); sleepLogs=loadSleep(); }); }
  String durationLabel(int minutes) {
    final h=minutes~/60, m=minutes%60;
    return h==0?'$m min':'${h}h ${m}m';
  }
  void error(Object e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save: $e'))); }
  Future<void> addWorkout({Map<String,Object?>? existing}) async {
    String activity = existing?['activity'] as String? ?? activities.first;
    String minutes = '${existing?['duration_minutes'] ?? 30}', notes = existing?['notes'] as String? ?? '';
    DateTime date = existing == null ? selected : DateTime.parse(existing['date'] as String);
    final key = GlobalKey<FormState>();
    final result = await showDialog<bool>(context:context, builder:(ctx) =>
      StatefulBuilder(builder:(ctx, update) => AlertDialog(
        title:const Text('Log workout'),
        content:SingleChildScrollView(child:Form(key:key, child:Column(mainAxisSize:MainAxisSize.min, children:[
          DropdownButtonFormField<String>(value:activity, items:[for(final a in activities) DropdownMenuItem(value:a,child:Text(a))],onChanged:(v) => update(() => activity=v!), decoration:const InputDecoration(labelText:'Activity')),
          TextFormField(initialValue:minutes, keyboardType:TextInputType.number, decoration:const InputDecoration(labelText:'Minutes'),
            validator:(v) { final n=int.tryParse(v??''); return n==null || n<1 || n>1440 ? 'Enter 1–1440 minutes' : null; }, onChanged:(v)=>minutes=v),
          TextButton(onPressed:() async { final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2000),lastDate:DateTime.now()); if(d!=null) update(()=>date=d); },child:Text(dayKey(date))),
          TextFormField(decoration:const InputDecoration(labelText:'Notes (optional)'),onChanged:(v)=>notes=v),
        ]))),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:(){if(key.currentState!.validate()) Navigator.pop(ctx,true);},child:const Text('Save'))],
      )));
    if(result!=true) return;
    try {
      final db=await AppDatabase.instance.database;
      final values={'date':dayKey(date),'activity':activity,'duration_minutes':int.parse(minutes),'notes':notes};
      if(existing==null){await db.insert('workouts',values);}else{await db.update('workouts',values,where:'id=?',whereArgs:[existing['id']]);}
      refresh();
    } catch(e) { error(e); }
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

  Future<void> sleep() async {
    final now=DateTime.now();
    DateTime start=now.subtract(const Duration(hours:8)), end=now;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:const Text('Log sleep'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final isStart in [true,false]) TextButton(onPressed:() async {
          final current=isStart?start:end;
          final d=await showDatePicker(context:ctx,initialDate:current,firstDate:DateTime(2000),lastDate:DateTime.now());
          if(d==null || !ctx.mounted) return;
          final t=await showTimePicker(context:ctx,initialTime:TimeOfDay.fromDateTime(current));
          if(t==null) return;
          update(() {final v=DateTime(d.year,d.month,d.day,t.hour,t.minute); if(isStart) start=v; else end=v;});
        },child:Text('${isStart?'Start':'End'}: ${dayKey(isStart?start:end)} ${TimeOfDay.fromDateTime(isStart?start:end).format(ctx)}')),
        Text('${end.difference(start).inMinutes} minutes'),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:end.isAfter(start)&&!end.isAfter(DateTime.now())?()=>Navigator.pop(ctx,true):null,child:const Text('Save'))],
    )));
    if(ok!=true) return;
    try { await (await AppDatabase.instance.database).insert('sleep_logs',{'start_at':start.toIso8601String(),'end_at':end.toIso8601String()}); refresh(); if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Sleep saved'))); } catch(e) { error(e); }
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String,Object?>>>(future:logs,builder:(ctx,s) {
    if(s.hasError) return Center(child:TextButton(onPressed:refresh,child:const Text('Retry loading fitness')));
    if(!s.hasData) return const Center(child:CircularProgressIndicator());
    final data=s.data!;
    final today=dayKey(DateTime.now());
    final minutes=data.where((r)=>r['date']==today).fold<int>(0,(a,r)=>a+(r['duration_minutes'] as int));
    return ListView(padding:const EdgeInsets.all(12),children:[
      Card(child:ListTile(leading:const Icon(Icons.fitness_center),title:const Text('Fitness dashboard'),subtitle:Text('Today: $minutes min · ${data.length} sessions total'))),
      Card(child:ListTile(leading:const Icon(Icons.calendar_today),title:const Text('Weekly programme'),subtitle:Text('Today: ${plan[DateTime.now().weekday-1]}'))),
      ExpansionTile(title:const Text('View weekly programme'),children:[
        for(var i=0;i<7;i++) ListTile(title:Text(['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][i]),subtitle:Text(plan[i])),
      ]),
      Wrap(spacing:8,children:[
        FilledButton.icon(onPressed:addWorkout,icon:const Icon(Icons.add),label:const Text('Log workout')),
        OutlinedButton.icon(onPressed:sleep,icon:const Icon(Icons.bedtime),label:const Text('Log sleep')),
      ]),
      const Padding(padding:EdgeInsets.all(12),child:Text('Workout history',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
      if(data.isEmpty) const Text('No workouts recorded yet.'),
      for(final r in data) Card(child:ListTile(
        title:Text(r['activity'] as String),
        subtitle:Text("${r['date']} · ${r['duration_minutes']} min\n${r['notes']??''}"),
        isThreeLine:(r['notes'] as String? ?? '').isNotEmpty,
        trailing:PopupMenuButton<String>(onSelected:(v){if(v=='edit')addWorkout(existing:r);if(v=='delete')deleteWorkout(r['id'] as int);},itemBuilder:(_)=>const [
          PopupMenuItem(value:'edit',child:Text('Edit')),
          PopupMenuItem(value:'delete',child:Text('Delete')),
        ]),
      )),
      const Padding(padding:EdgeInsets.fromLTRB(12,24,12,8),child:Text('Sleep & recovery',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),
      FutureBuilder<List<Map<String,Object?>>>(future:sleepLogs,builder:(ctx,ss){
        if(ss.hasError)return TextButton(onPressed:refresh,child:const Text('Could not load sleep history — retry'));
        if(!ss.hasData)return const Center(child:CircularProgressIndicator());
        final entries=ss.data!;
        final valid=entries.where((r){
          final a=DateTime.tryParse(r['start_at'] as String? ?? '');
          final b=DateTime.tryParse(r['end_at'] as String? ?? '');
          return a!=null&&b!=null&&b.isAfter(a);
        }).toList();
        final average=valid.isEmpty?0:valid.fold<int>(0,(sum,r)=>sum+DateTime.parse(r['end_at'] as String).difference(DateTime.parse(r['start_at'] as String)).inMinutes)~/valid.length;
        return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Card(child:ListTile(leading:const Icon(Icons.bedtime_outlined),title:Text(valid.isEmpty?'No sleep records':'Average recorded sleep: ${durationLabel(average)}'),subtitle:Text('${valid.length} valid records · latest 30'))),
          if(valid.isEmpty)const Padding(padding:EdgeInsets.all(8),child:Text('Log sleep to build your recovery history.')),
          for(final r in valid)Card(child:ListTile(
            title:Text(durationLabel(DateTime.parse(r['end_at'] as String).difference(DateTime.parse(r['start_at'] as String)).inMinutes)),
            subtitle:Text('${DateTime.parse(r['start_at'] as String).toLocal()} → ${DateTime.parse(r['end_at'] as String).toLocal()}'),
          )),
        ]);
      }),
    ]);
  });
}
