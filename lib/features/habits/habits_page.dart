import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../fitness/fitness_page.dart' show dayKey;

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});
  @override
  State<HabitsPage> createState()=>_HabitsPageState();
}
class _HabitsPageState extends State<HabitsPage> {
  late Future<List<Map<String,Object?>>> habits;
  @override
  void initState(){super.initState(); habits=load();}
  Future<List<Map<String,Object?>>> load() async {
    final db=await AppDatabase.instance.database;
    return db.rawQuery('SELECT h.*, COALESCE(l.completed,0) AS done FROM habits h LEFT JOIN habit_logs l ON l.habit_id=h.id AND l.date=? WHERE h.archived=0 ORDER BY h.id',[dayKey(DateTime.now())]);
  }
  void refresh(){if(mounted) setState(()=>habits=load());}
  void error(Object e){if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save: $e')));}
  Future<void> add() async {
    String title='';
    final key=GlobalKey<FormState>();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('New daily habit'),
      content:Form(key:key,child:TextFormField(autofocus:true,decoration:const InputDecoration(labelText:'Habit name'),onChanged:(v)=>title=v,
        validator:(v)=>(v??'').trim().isEmpty?'Enter a name':null)),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:(){if(key.currentState!.validate()) Navigator.pop(ctx,true);},child:const Text('Save'))],
    ));
    if(ok!=true) return;
    try{await (await AppDatabase.instance.database).insert('habits',{'title':title.trim(),'frequency':'daily'}); refresh();}catch(e){error(e);}
  }
  Future<void> toggle(int id,bool done) async {
    try{
      final db=await AppDatabase.instance.database;
      await db.insert('habit_logs',{'habit_id':id,'date':dayKey(DateTime.now()),'completed':done?1:0},conflictAlgorithm:ConflictAlgorithm.replace);
      refresh();
    }catch(e){error(e);}
  }
  Future<void> archive(int id) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Archive habit?'),content:const Text('History will be retained.'),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Archive'))]));
    if(ok!=true) return;
    try{await (await AppDatabase.instance.database).update('habits',{'archived':1},where:'id=?',whereArgs:[id]); refresh();}catch(e){error(e);}
  }
  @override
  Widget build(BuildContext context)=>Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(onPressed:add,icon:const Icon(Icons.add),label:const Text('Add daily habit'))),
    Expanded(child:FutureBuilder<List<Map<String,Object?>>>(future:habits,builder:(ctx,s){
      if(s.hasError) return Center(child:TextButton(onPressed:refresh,child:const Text('Retry')));
      if(!s.hasData) return const Center(child:CircularProgressIndicator());
      final rows=s.data!;
      final done=rows.where((r)=>r['done']==1).length;
      return ListView(padding:const EdgeInsets.all(12),children:[
        Card(child:ListTile(title:const Text('Daily habits'),subtitle:Text('$done of ${rows.length} completed'))),
        if(rows.isEmpty) const Text('Add a habit to begin.'),
        for(final r in rows) Card(child:CheckboxListTile(title:Text(r['title'] as String),value:r['done']==1,
          onChanged:(v)=>toggle(r['id'] as int,v??false),
          secondary:IconButton(tooltip:'Archive',icon:const Icon(Icons.archive_outlined),onPressed:()=>archive(r['id'] as int)))),
      ]);
    })),
  ]);
}
