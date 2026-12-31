import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});
  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  late Future<List<Map<String, Object?>>> goals;
  @override
  void initState() { super.initState(); goals = load(); }
  Future<List<Map<String, Object?>>> load() async {
    final db = await AppDatabase.instance.database;
    return db.rawQuery('SELECT g.*, COUNT(m.id) AS total, COALESCE(SUM(m.done),0) AS done FROM goals g LEFT JOIN milestones m ON m.goal_id=g.id GROUP BY g.id ORDER BY g.id DESC');
  }
  void refresh() { if (mounted) setState(() => goals = load()); }
  Future<void> editGoal([Map<String,Object?>? existing]) async {
    final title=TextEditingController(text:existing?['title'] as String? ?? '');
    final notes=TextEditingController(text:existing?['notes'] as String? ?? '');
    String category=existing?['category'] as String? ?? 'Personal';
    String priority=existing?['priority'] as String? ?? 'medium';
    String period=existing?['period'] as String? ?? 'monthly';
    DateTime? date=DateTime.tryParse(existing?['target_date'] as String? ?? '');
    final result=await showDialog<Map<String,Object?>>(context:context,builder:(ctx)=>
      StatefulBuilder(builder:(ctx,set)=>AlertDialog(
        title:Text(existing==null?'New goal':'Edit goal'),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          TextField(controller:title,decoration:const InputDecoration(labelText:'Goal title')),
          TextField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Notes (optional)')),
          DropdownButtonFormField<String>(value:category,decoration:const InputDecoration(labelText:'Category'),
            items:['Personal','Academic','Programming','Fitness','Other'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>set(()=>category=v!)),
          DropdownButtonFormField<String>(value:priority,decoration:const InputDecoration(labelText:'Priority'),
            items:['low','medium','high'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>set(()=>priority=v!)),
          DropdownButtonFormField<String>(value:period,decoration:const InputDecoration(labelText:'Period'),
            items:['daily','weekly','monthly','annual'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>set(()=>period=v!)),
          TextButton(onPressed:()async{
            final d=await showDatePicker(context:ctx,firstDate:DateTime(2000),lastDate:DateTime(2100),initialDate:date??DateTime.now());
            if(d!=null&&ctx.mounted)set(()=>date=d);
          },child:Text(date==null?'Set target date':'Target: ${date!.toIso8601String().substring(0,10)}')),
          if(date!=null)TextButton(onPressed:()=>set(()=>date=null),child:const Text('Clear target date')),
        ])),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
          FilledButton(onPressed:(){
            if(title.text.trim().isEmpty)return;
            Navigator.pop(ctx,{'title':title.text.trim(),'notes':notes.text.trim(),'category':category,
              'priority':priority,'period':period,'target_date':date?.toIso8601String().substring(0,10)});
          },child:const Text('Save')),
        ],
      )));
    title.dispose();notes.dispose();
    if(result==null)return;
    try{
      final db=await AppDatabase.instance.database;
      if(existing==null){await db.insert('goals',result);}
      else{await db.update('goals',result,where:'id=?',whereArgs:[existing['id']]);}
      refresh();
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save goal: $e')));
    }
  }
  Future<void> addGoal() => editGoal();
  Future<void> detail(Map<String,Object?> goal) async {
    final id = goal['id'] as int;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _GoalDetail(id: id, title: goal['title'] as String)));
    refresh();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Goals')),
    floatingActionButton: FloatingActionButton(onPressed: addGoal, child: const Icon(Icons.add)),
    body: FutureBuilder<List<Map<String,Object?>>>(future:goals, builder:(context,s) {
      if (s.hasError) return Center(child:TextButton(onPressed:refresh, child:const Text('Could not load goals. Retry')));
      if (!s.hasData) return const Center(child:CircularProgressIndicator());
      if (s.data!.isEmpty) return const Center(child:Text('No goals yet. Add a goal to begin.'));
      return ListView(children: [for(final g in s.data!)
        Card(child: ListTile(onTap:()=>detail(g), title:Text(g['title'] as String),
          subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
            Text("${g['category']} · ${g['period']} · ${g['priority']} · ${g['status']}"),
            if(g['target_date'] != null) Text('Due: ${g['target_date']}'),
            if((g['total'] as int)>0) LinearProgressIndicator(value:(g['done'] as int)/(g['total'] as int)),
            Text("${g['done']}/${g['total']} milestones"),
          ]), trailing:PopupMenuButton<String>(
            onSelected:(v){if(v=='edit')editGoal(g);if(v=='open')detail(g);},
            itemBuilder:(_)=>const [
              PopupMenuItem(value:'open',child:Text('Milestones')),
              PopupMenuItem(value:'edit',child:Text('Edit goal')),
            ],
          )))]);
    }),
  );
}

class _GoalDetail extends StatefulWidget {
  final int id;
  final String title;
  const _GoalDetail({required this.id, required this.title});
  @override
  State<_GoalDetail> createState()=>_GoalDetailState();
}
class _GoalDetailState extends State<_GoalDetail> {
  late Future<List<Map<String,Object?>>> items;
  @override
  void initState(){super.initState(); items=load();}
  Future<List<Map<String,Object?>>> load() async {
    final db=await AppDatabase.instance.database;
    return db.query('milestones',where:'goal_id=?',whereArgs:[widget.id],orderBy:'id');
  }
  void refresh(){if(mounted)setState(()=>items=load());}
  Future<void> add() async {
    final c=TextEditingController();
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Add milestone'),content:TextField(controller:c,decoration:const InputDecoration(labelText:'Milestone')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
      FilledButton(onPressed:(){if(c.text.trim().isNotEmpty)Navigator.pop(ctx,c.text.trim());},child:const Text('Save'))]));
    c.dispose();
    if(value!=null){final db=await AppDatabase.instance.database; await db.insert('milestones',{'goal_id':widget.id,'title':value}); refresh();}
  }
  Future<void> toggle(int id,bool done) async {
    final db=await AppDatabase.instance.database;
    await db.update('milestones',{'done':done?1:0},where:'id=? AND goal_id=?',whereArgs:[id,widget.id]); refresh();
  }
  Future<void> status(String value) async {
    final db=await AppDatabase.instance.database;
    await db.update('goals',{'status':value},where:'id=?',whereArgs:[widget.id]);
    if(mounted) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.title),actions:[
      PopupMenuButton<String>(onSelected:status,itemBuilder:(_)=>[
        const PopupMenuItem(value:'active',child:Text('Set active')),
        const PopupMenuItem(value:'completed',child:Text('Complete goal')),
        const PopupMenuItem(value:'archived',child:Text('Archive goal')),
      ])]),
    floatingActionButton:FloatingActionButton(onPressed:add,child:const Icon(Icons.add)),
    body:FutureBuilder<List<Map<String,Object?>>>(future:items,builder:(context,s){
      if(s.hasError)return Center(child:TextButton(onPressed:refresh,child:const Text('Retry')));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      if(s.data!.isEmpty)return const Center(child:Text('Add a milestone.'));
      return ListView(children:[for(final m in s.data!) CheckboxListTile(
        title:Text(m['title'] as String),value:m['done']==1,onChanged:(v)=>toggle(m['id'] as int,v??false))]);
    }),
  );
}
