import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});
  @override
  State<JournalPage> createState()=>_JournalPageState();
}
class _JournalPageState extends State<JournalPage> {
  late Future<List<Map<String,Object?>>> entries;
  @override
  void initState(){super.initState(); entries=load();}
  Future<List<Map<String,Object?>>> load() async {
    final db=await AppDatabase.instance.database;
    return db.query('journal',orderBy:'date DESC, id DESC');
  }
  void refresh(){if(mounted)setState(()=>entries=load());}
  Future<void> edit([Map<String,Object?>? entry]) async {
    final fields=[TextEditingController(text:entry?['content'] as String? ?? ''),
      TextEditingController(text:entry?['achievements'] as String? ?? ''),
      TextEditingController(text:entry?['lessons'] as String? ?? ''),
      TextEditingController(text:entry?['tomorrow'] as String? ?? '')];
    final result=await showDialog<Map<String,Object?>>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(entry==null?'New reflection':'Edit reflection'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        for(var i=0;i<fields.length;i++) Padding(padding:const EdgeInsets.only(bottom:8),
          child:TextField(controller:fields[i],maxLines:3,decoration:InputDecoration(
            labelText:['Reflection','Achievements','Lessons learned','Tomorrow priorities'][i]))),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:(){
          if(fields.every((c)=>c.text.trim().isEmpty))return;
          Navigator.pop(ctx,{'date':entry?['date'] ?? DateTime.now().toIso8601String().substring(0,10),
            'content':fields[0].text.trim(),'achievements':fields[1].text.trim(),
            'lessons':fields[2].text.trim(),'tomorrow':fields[3].text.trim()});
        },child:const Text('Save'))]));
    for(final c in fields){c.dispose();}
    if(result==null)return;
    final db=await AppDatabase.instance.database;
    if(entry==null){await db.insert('journal',result);}
    else {await db.update('journal',result,where:'id=?',whereArgs:[entry['id']]);}
    refresh();
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Personal journal')),
    floatingActionButton:FloatingActionButton(onPressed:()=>edit(),child:const Icon(Icons.add)),
    body:FutureBuilder<List<Map<String,Object?>>>(future:entries,builder:(context,s){
      if(s.hasError)return Center(child:TextButton(onPressed:refresh,child:const Text('Retry')));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      if(s.data!.isEmpty)return const Center(child:Text('No reflections yet.'));
      return ListView(children:[for(final e in s.data!) Card(child:ListTile(
        title:Text(e['date'] as String),subtitle:Text((e['content'] as String).isEmpty?'Journal entry':e['content'] as String,maxLines:2,overflow:TextOverflow.ellipsis),
        trailing:const Icon(Icons.edit_outlined),onTap:()=>edit(e)))]);
    }),
  );
}
