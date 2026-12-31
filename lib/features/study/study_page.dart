import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';
import '../../core/notifications/notification_service.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key});
  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  late Future<List<Map<String,Object?>>> sessions;

  @override
  void initState(){super.initState();sessions=load();}

  Future<List<Map<String,Object?>>> load() async =>
    (await AppDatabase.instance.database).query('study_sessions',orderBy:'starts_at ASC');

  void refresh(){if(mounted)setState(()=>sessions=load());}

  Future<void> syncRemindersSafely() async {
    try{await NotificationService.instance.syncStudyReminders();}
    catch(e){debugPrint('Study reminders could not be refreshed: $e');}
  }

  void error(Object e){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Study action failed: $e')));
  }

  Future<void> editSession([Map<String,Object?>? existing]) async {
    final title=TextEditingController(text:existing?['title'] as String? ?? '');
    final subject=TextEditingController(text:existing?['subject'] as String? ?? '');
    final notes=TextEditingController(text:existing?['notes'] as String? ?? '');
    final actual=TextEditingController(text:existing?['actual_minutes']?.toString() ?? '');
    DateTime start=existing==null?DateTime.now():DateTime.parse(existing['starts_at'] as String).toLocal();
    int duration=existing==null?60:DateTime.parse(existing['ends_at'] as String).difference(DateTime.parse(existing['starts_at'] as String)).inMinutes;
    if(![15,30,45,60,90,120,180].contains(duration))duration=60;
    final key=GlobalKey<FormState>();

    final values=await showDialog<Map<String,Object?>>(context:context,builder:(ctx)=>
      StatefulBuilder(builder:(ctx,set)=>AlertDialog(
        title:Text(existing==null?'Schedule study':'Edit study session'),
        content:SingleChildScrollView(child:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
          TextFormField(controller:title,decoration:const InputDecoration(labelText:'Session title'),
            validator:(v)=>(v??'').trim().isEmpty?'Enter a title':null),
          TextField(controller:subject,decoration:const InputDecoration(labelText:'Subject (optional)')),
          TextButton.icon(
            onPressed:()async{
              final date=await showDatePicker(context:ctx,initialDate:start,firstDate:DateTime(2000),lastDate:DateTime(2100));
              if(date==null||!ctx.mounted)return;
              final time=await showTimePicker(context:ctx,initialTime:TimeOfDay.fromDateTime(start));
              if(time!=null)set(()=>start=DateTime(date.year,date.month,date.day,time.hour,time.minute));
            },
            icon:const Icon(Icons.event),
            label:Text('Starts: ${start.toLocal().toString().substring(0,16)}'),
          ),
          DropdownButtonFormField<int>(
            value:duration,
            decoration:const InputDecoration(labelText:'Planned duration'),
            items:[for(final n in [15,30,45,60,90,120,180])DropdownMenuItem(value:n,child:Text('$n minutes'))],
            onChanged:(v){if(v!=null)set(()=>duration=v);},
          ),
          TextFormField(controller:actual,keyboardType:TextInputType.number,
            decoration:const InputDecoration(labelText:'Actual study minutes (optional)'),
            validator:(v){
              if((v??'').trim().isEmpty)return null;
              final n=int.tryParse(v!);
              return n==null||n<0||n>1440?'Enter 0–1440 minutes or leave blank':null;
            }),
          TextField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Notes (optional)')),
          if(existing?['status']=='completed')
            const Padding(padding:EdgeInsets.only(top:8),child:Text('Editing this session keeps its completion status.')),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
          FilledButton(onPressed:(){
            if(!key.currentState!.validate())return;
            final startUtc=start.toUtc();
            final actualValue=actual.text.trim().isEmpty?null:int.parse(actual.text.trim());
            Navigator.pop(ctx,{
              'title':title.text.trim(),
              'subject':subject.text.trim(),
              'starts_at':startUtc.toIso8601String(),
              'ends_at':startUtc.add(Duration(minutes:duration)).toIso8601String(),
              'actual_minutes':actualValue,
              'notes':notes.text.trim(),
            });
          },child:const Text('Save')),
        ],
      )));
    title.dispose();subject.dispose();notes.dispose();actual.dispose();
    if(values==null)return;
    try{
      final db=await AppDatabase.instance.database;
      if(existing==null){
        await db.insert('study_sessions',{...values,'status':'planned'});
      }else{
        await db.update('study_sessions',values,where:'id=?',whereArgs:[existing['id']]);
      }
      refresh();
      await syncRemindersSafely();
    }catch(e){error(e);}
  }

  Future<void> complete(Map<String,Object?> session) async {
    final scheduled=DateTime.parse(session['ends_at'] as String)
      .difference(DateTime.parse(session['starts_at'] as String)).inMinutes;
    final actual=TextEditingController(text:(session['actual_minutes'] as num?)?.toInt().toString() ?? scheduled.toString());
    final key=GlobalKey<FormState>();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Complete study session'),
      content:Form(key:key,child:TextFormField(controller:actual,keyboardType:TextInputType.number,
        decoration:const InputDecoration(labelText:'Actual minutes studied'),
        validator:(v){final n=int.tryParse(v??'');return n==null||n<0||n>1440?'Enter 0–1440 minutes':null;},
      )),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Mark complete')),
      ],
    ));
    if(ok==true){
      try{
        await (await AppDatabase.instance.database).update('study_sessions',{
          'status':'completed','actual_minutes':int.parse(actual.text),
          'completed_at':DateTime.now().toUtc().toIso8601String(),
        },where:'id=?',whereArgs:[session['id']]);
        refresh();
        await syncRemindersSafely();
      }catch(e){error(e);}
    }
    actual.dispose();
  }

  Future<void> reopen(int id) async {
    try{
      await (await AppDatabase.instance.database).update('study_sessions',{
        'status':'planned','completed_at':null,
      },where:'id=?',whereArgs:[id]);
      refresh();
      await syncRemindersSafely();
    }catch(e){error(e);}
  }

  Future<void> remove(int id) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Delete study session?'),
      content:const Text('This removes the scheduled session and its completion record.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete')),
      ],
    ));
    if(ok!=true)return;
    try{
      await (await AppDatabase.instance.database).delete('study_sessions',where:'id=?',whereArgs:[id]);
      refresh();
      await syncRemindersSafely();
    }catch(e){error(e);}
  }

  @override
  Widget build(BuildContext context)=>Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(
      onPressed:()=>editSession(),icon:const Icon(Icons.add),label:const Text('Schedule session'))),
    Expanded(child:FutureBuilder<List<Map<String,Object?>>>(future:sessions,builder:(ctx,s){
      if(s.hasError)return Center(child:TextButton(onPressed:refresh,child:const Text('Could not load study sessions — retry')));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      if(s.data!.isEmpty)return const Center(child:Text('No study sessions yet'));
      final rows=s.data!;
      final planned=rows.where((r)=>r['status']=='planned').length;
      final completed=rows.where((r)=>r['status']=='completed').length;
      return ListView(padding:const EdgeInsets.fromLTRB(12,0,12,12),children:[
        Card(child:ListTile(
          leading:const Icon(Icons.school_outlined),
          title:const Text('Study overview'),
          subtitle:Text('$planned planned · $completed completed sessions'),
        )),
        for(final item in rows)Card(child:ListTile(
          title:Text(item['title'] as String),
          subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${item['subject']} · ${DateTime.parse(item['starts_at'] as String).toLocal().toString().substring(0,16)}'),
            Text('${item['status']} · ${DateTime.parse(item['ends_at'] as String).difference(DateTime.parse(item['starts_at'] as String)).inMinutes} planned min${item['actual_minutes']==null?'':' · ${item['actual_minutes']} actual min'}'),
            if((item['notes'] as String? ?? '').isNotEmpty)Text(item['notes'] as String),
          ]),
          isThreeLine:true,
          trailing:PopupMenuButton<String>(
            onSelected:(v){
              if(v=='edit')editSession(item);
              if(v=='complete')complete(item);
              if(v=='reopen')reopen(item['id'] as int);
              if(v=='delete')remove(item['id'] as int);
            },
            itemBuilder:(_)=>[
              const PopupMenuItem(value:'edit',child:Text('Edit session')),
              if(item['status']=='planned')const PopupMenuItem(value:'complete',child:Text('Mark complete')),
              if(item['status']=='completed')const PopupMenuItem(value:'reopen',child:Text('Reopen')),
              const PopupMenuItem(value:'delete',child:Text('Delete')),
            ],
          ),
        )),
      ]);
    })),
  ]);
}
