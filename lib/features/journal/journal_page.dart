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
  void initState(){super.initState();entries=load();}

  Future<List<Map<String,Object?>>> load() async {
    final db=await AppDatabase.instance.database;
    return db.query('journal',orderBy:'date DESC,id DESC');
  }

  void refresh(){if(mounted)setState(()=>entries=load());}

  Widget ratingInput(String label,int? value,ValueChanged<int?> onChanged) {
    const labels=['1','2','3','4','5'];
    return Padding(
      padding:const EdgeInsets.only(top:12),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(label,style:const TextStyle(fontWeight:FontWeight.w600)),
        const SizedBox(height:6),
        Wrap(spacing:6,children:[
          for(var i=1;i<=5;i++) ChoiceChip(
            label:Text(labels[i-1]),
            selected:value==i,
            onSelected:(selected)=>onChanged(selected?i:null),
          ),
          if(value!=null)TextButton(onPressed:()=>onChanged(null),child:const Text('Clear')),
        ]),
      ]),
    );
  }

  Future<void> edit([Map<String,Object?>? entry]) async {
    final fields=[
      TextEditingController(text:entry?['content'] as String? ?? ''),
      TextEditingController(text:entry?['achievements'] as String? ?? ''),
      TextEditingController(text:entry?['lessons'] as String? ?? ''),
      TextEditingController(text:entry?['tomorrow'] as String? ?? ''),
    ];
    int? mood=(entry?['mood'] as num?)?.toInt();
    int? productivity=(entry?['productivity'] as num?)?.toInt();

    final result=await showDialog<Map<String,Object?>>(
      context:context,
      builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
        title:Text(entry==null?'New reflection':'Edit reflection'),
        content:SingleChildScrollView(child:Column(
          mainAxisSize:MainAxisSize.min,
          children:[
            for(var i=0;i<fields.length;i++) Padding(
              padding:const EdgeInsets.only(bottom:8),
              child:TextField(
                controller:fields[i],
                maxLines:3,
                decoration:InputDecoration(
                  labelText:['Reflection','Achievements','Lessons learned','Tomorrow priorities'][i],
                ),
              ),
            ),
            ratingInput('Mood (1 = very low, 5 = very good)',mood,(v)=>set(()=>mood=v)),
            ratingInput('Productivity (1 = very low, 5 = very high)',productivity,(v)=>set(()=>productivity=v)),
          ],
        )),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
          FilledButton(onPressed:(){
            if(fields.every((c)=>c.text.trim().isEmpty)&&mood==null&&productivity==null)return;
            Navigator.pop(ctx,{
              'date':entry?['date'] ?? DateTime.now().toIso8601String().substring(0,10),
              'content':fields[0].text.trim(),
              'achievements':fields[1].text.trim(),
              'lessons':fields[2].text.trim(),
              'tomorrow':fields[3].text.trim(),
              'mood':mood,
              'productivity':productivity,
            });
          },child:const Text('Save')),
        ],
      )),
    );

    for(final field in fields){field.dispose();}
    if(result==null)return;
    try{
      final db=await AppDatabase.instance.database;
      if(entry==null){await db.insert('journal',result);}
      else{await db.update('journal',result,where:'id=?',whereArgs:[entry['id']]);}
      refresh();
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save journal entry: $e')));
    }
  }

  Future<void> remove(Map<String,Object?> entry) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Delete journal entry?'),
      content:const Text('This entry will be permanently removed from this device.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete')),
      ],
    ));
    if(ok!=true)return;
    try{
      await (await AppDatabase.instance.database).delete('journal',where:'id=?',whereArgs:[entry['id']]);
      refresh();
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not delete entry: $e')));
    }
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Personal journal')),
    floatingActionButton:FloatingActionButton(onPressed:()=>edit(),child:const Icon(Icons.add)),
    body:FutureBuilder<List<Map<String,Object?>>>(future:entries,builder:(context,s){
      if(s.hasError)return Center(child:TextButton(onPressed:refresh,child:const Text('Could not load journal — retry')));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      if(s.data!.isEmpty)return const Center(child:Text('No reflections yet.'));
      return ListView(padding:const EdgeInsets.all(12),children:[
        for(final e in s.data!) Card(child:ListTile(
          title:Text(e['date'] as String),
          subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text((e['content'] as String).isEmpty?'Journal entry':e['content'] as String,maxLines:2,overflow:TextOverflow.ellipsis),
            if(e['mood']!=null||e['productivity']!=null)
              Text('Mood: ${e['mood']??'—'}/5 · Productivity: ${e['productivity']??'—'}/5'),
          ]),
          isThreeLine:e['mood']!=null||e['productivity']!=null,
          onTap:()=>edit(e),
          trailing:PopupMenuButton<String>(
            onSelected:(v){if(v=='edit')edit(e);if(v=='delete')remove(e);},
            itemBuilder:(_)=>const [
              PopupMenuItem(value:'edit',child:Text('Edit')),
              PopupMenuItem(value:'delete',child:Text('Delete')),
            ],
          ),
        )),
      ]);
    }),
  );
}
