import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../fitness/fitness_page.dart' show dayKey;

int calculateCurrentHabitStreak(Set<String> completedDays,DateTime today) {
  var cursor=DateTime(today.year,today.month,today.day);
  if(!completedDays.contains(dayKey(cursor)))cursor=cursor.subtract(const Duration(days:1));
  var streak=0;
  while(streak<366&&completedDays.contains(dayKey(cursor))){
    streak++;
    cursor=cursor.subtract(const Duration(days:1));
  }
  return streak;
}

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});
  @override
  State<HabitsPage> createState()=>_HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  late Future<List<Map<String,Object?>>> habits;

  @override
  void initState(){super.initState();habits=load();}

  Future<List<Map<String,Object?>>> load() async {
    final db=await AppDatabase.instance.database;
    final definitions=await db.query('habits',where:'archived=0',orderBy:'id');
    if(definitions.isEmpty)return [];
    final ids=definitions.map((r)=>(r['id'] as num).toInt()).toList();
    final placeholders=List.filled(ids.length,'?').join(',');
    final today=DateTime.now();
    final todayKey=dayKey(today);
    final weekStart=dayKey(today.subtract(const Duration(days:6)));
    final monthStart=dayKey(today.subtract(const Duration(days:29)));
    final historyStart=dayKey(today.subtract(const Duration(days:365)));
    final logs=await db.rawQuery(
      'SELECT habit_id,date,completed FROM habit_logs WHERE habit_id IN ($placeholders) AND date>=? ORDER BY date DESC',
      [...ids,historyStart],
    );
    final completedByHabit=<int,Set<String>>{};
    for(final row in logs){
      if((row['completed'] as num?)?.toInt()!=1)continue;
      final id=(row['habit_id'] as num).toInt();
      (completedByHabit[id]??=<String>{}).add(row['date'] as String);
    }
    return definitions.map((habit){
      final id=(habit['id'] as num).toInt();
      final completed=completedByHabit[id]??<String>{};
      final streak=calculateCurrentHabitStreak(completed,today);
      final weekCount=completed.where((d)=>d.compareTo(weekStart)>=0).length;
      final monthCount=completed.where((d)=>d.compareTo(monthStart)>=0).length;
      return <String,Object?>{
        ...habit,
        'done':completed.contains(todayKey)?1:0,
        'week_done':weekCount,
        'month_done':monthCount,
        'streak':streak,
      };
    }).toList();
  }

  void refresh(){if(mounted)setState(()=>habits=load());}
  void error(Object e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save: $e')));}

  Future<void> add() async {
    final title=TextEditingController();
    final key=GlobalKey<FormState>();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('New daily habit'),
      content:Form(key:key,child:TextFormField(controller:title,autofocus:true,
        decoration:const InputDecoration(labelText:'Habit name'),
        validator:(v)=>(v??'').trim().isEmpty?'Enter a name':null)),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save')),
      ],
    ));
    if(ok==true){
      try{await (await AppDatabase.instance.database).insert('habits',{'title':title.text.trim(),'frequency':'daily'});refresh();}
      catch(e){error(e);}
    }
    title.dispose();
  }

  Future<void> edit(int id,String initial) async {
    final title=TextEditingController(text:initial);
    final key=GlobalKey<FormState>();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Edit habit'),
      content:Form(key:key,child:TextFormField(controller:title,
        decoration:const InputDecoration(labelText:'Habit name'),
        validator:(v)=>(v??'').trim().isEmpty?'Enter a name':null)),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save')),
      ],
    ));
    if(ok==true){
      try{await (await AppDatabase.instance.database).update('habits',{'title':title.text.trim()},where:'id=?',whereArgs:[id]);refresh();}
      catch(e){error(e);}
    }
    title.dispose();
  }

  Future<void> toggle(int id,bool done) async {
    try{
      final db=await AppDatabase.instance.database;
      await db.insert('habit_logs',{'habit_id':id,'date':dayKey(DateTime.now()),'completed':done?1:0},conflictAlgorithm:ConflictAlgorithm.replace);
      refresh();
    }catch(e){error(e);}
  }

  Future<void> archive(int id) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Archive habit?'),
      content:const Text('History will be retained.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Archive')),
      ],
    ));
    if(ok!=true)return;
    try{await (await AppDatabase.instance.database).update('habits',{'archived':1},where:'id=?',whereArgs:[id]);refresh();}
    catch(e){error(e);}
  }

  @override
  Widget build(BuildContext context)=>Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(
      onPressed:add,icon:const Icon(Icons.add),label:const Text('Add daily habit'))),
    Expanded(child:FutureBuilder<List<Map<String,Object?>>>(future:habits,builder:(ctx,s){
      if(s.hasError)return Center(child:TextButton(onPressed:refresh,child:const Text('Could not load habits — retry')));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      final rows=s.data!;
      final done=rows.where((r)=>r['done']==1).length;
      final activeStreaks=rows.where((r)=>(r['streak'] as int)>0).length;
      return ListView(padding:const EdgeInsets.all(12),children:[
        Card(child:ListTile(
          leading:const Icon(Icons.check_circle_outline),
          title:const Text('Daily habits'),
          subtitle:Text('$done of ${rows.length} completed today · $activeStreaks active streaks'),
        )),
        if(rows.isEmpty)const Text('Add a habit to begin.'),
        for(final r in rows)Card(child:Padding(
          padding:const EdgeInsets.symmetric(vertical:4),
          child:Column(children:[
            CheckboxListTile(
              title:Text(r['title'] as String),
              value:r['done']==1,
              onChanged:(v)=>toggle(r['id'] as int,v??false),
              secondary:PopupMenuButton<String>(
                onSelected:(v){
                  if(v=='edit')edit(r['id'] as int,r['title'] as String);
                  if(v=='archive')archive(r['id'] as int);
                },
                itemBuilder:(_)=>const [
                  PopupMenuItem(value:'edit',child:Text('Edit habit')),
                  PopupMenuItem(value:'archive',child:Text('Archive')),
                ],
              ),
            ),
            Padding(
              padding:const EdgeInsets.fromLTRB(16,0,16,12),
              child:Row(children:[
                Icon(Icons.local_fire_department_outlined,size:16,color:Theme.of(context).colorScheme.secondary),
                const SizedBox(width:4),
                Text('${r['streak']} day streak'),
                const Spacer(),
                Text('7d: ${r['week_done']}/7  ·  30d: ${r['month_done']}/30',
                  style:Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
        )),
      ]);
    })),
  ]);
}
