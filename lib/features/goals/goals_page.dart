import 'package:flutter/material.dart';

import '../../core/widgets/app_widgets.dart';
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addGoal,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New goal'),
      ),
      body: FutureBuilder<List<Map<String,Object?>>>(
        future: goals,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorState(
              message: 'Goals could not be loaded. Your existing goals are unchanged.',
              onRetry: refresh,
            );
          }
          if (!snapshot.hasData) return const AppLoadingState();
          final rows = snapshot.data!;
          final active = rows.where((g) => g['status'] == 'active').length;
          final completed = rows.where((g) => g['status'] == 'completed').length;
          final totalMilestones = rows.fold<int>(
            0, (sum, g) => sum + ((g['total'] as num?)?.toInt() ?? 0),
          );
          final doneMilestones = rows.fold<int>(
            0, (sum, g) => sum + ((g['done'] as num?)?.toInt() ?? 0),
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
            children: [
              const AppPageHeader(
                eyebrow: 'LONG-TERM DIRECTION',
                title: 'Goals & milestones',
                subtitle: 'Turn larger ambitions into measurable steps.',
                icon: Icons.flag_rounded,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppMetricCard(
                      label: 'Active goals',
                      value: '$active',
                      icon: Icons.track_changes_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppMetricCard(
                      label: 'Completed goals',
                      value: '$completed',
                      icon: Icons.emoji_events_outlined,
                      accent: Theme.of(context).colorScheme.tertiary,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(3, 3, 3, 14),
                child: Text(
                  'Milestones completed: $doneMilestones / $totalMilestones',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const AppSectionHeader(
                title: 'Your goals',
                subtitle: 'Open a goal to manage its milestones',
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                AppEmptyState(
                  icon: Icons.flag_outlined,
                  title: 'Give your effort a direction',
                  message: 'Create a goal and define the milestones that will move it forward.',
                  actionLabel: 'Create a goal',
                  onAction: () => addGoal(),
                ),
              for (final g in rows)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => detail(g),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(g['title'] as String,
                                    style: Theme.of(context).textTheme.titleMedium),
                              ),
                              AppStatusChip(
                                label: g['status'] as String? ?? 'active',
                                status: g['status'] as String?,
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Goal actions',
                                onSelected: (v) {
                                  if (v == 'edit') editGoal(g);
                                  if (v == 'open') detail(g);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'open', child: Text('Milestones')),
                                  PopupMenuItem(value: 'edit', child: Text('Edit goal')),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            '${g['category']} · ${g['period']} · ${g['priority']} priority',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (g['target_date'] != null) ...[
                            const SizedBox(height: 5),
                            Text('Target date: ${g['target_date']}',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                          const SizedBox(height: 10),
                          Builder(builder: (context) {
                            final total = (g['total'] as num? ?? 0).toInt();
                            final done = (g['done'] as num? ?? 0).toInt();
                            final progress = total == 0 ? 0.0 : done / total;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(value: progress, minHeight: 7),
                                ),
                                const SizedBox(height: 5),
                                Text('$done / $total milestones complete',
                                    style: Theme.of(context).textTheme.bodySmall),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Goal status',
            onSelected: status,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'active', child: Text('Set active')),
              PopupMenuItem(value: 'completed', child: Text('Complete goal')),
              PopupMenuItem(value: 'archived', child: Text('Archive goal')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Milestone'),
      ),
      body: FutureBuilder<List<Map<String,Object?>>>(
        future: items,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorState(
              message: 'Goal milestones could not be loaded.',
              onRetry: refresh,
            );
          }
          if (!snapshot.hasData) return const AppLoadingState();
          final rows = snapshot.data!;
          final completed = rows.where((m) => m['done'] == 1).length;
          final progress = rows.isEmpty ? 0.0 : completed / rows.length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
            children: [
              AppPageHeader(
                eyebrow: 'GOAL MILESTONES',
                title: 'Milestone checklist',
                subtitle: 'Mark each meaningful step as you make progress.',
                icon: Icons.flag_rounded,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppMetricCard(
                      label: 'Completed',
                      value: '$completed / ${rows.length}',
                      icon: Icons.task_alt_rounded,
                      accent: Theme.of(context).colorScheme.tertiary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppMetricCard(
                      label: 'Progress',
                      value: '${(progress * 100).round()}%',
                      icon: Icons.trending_up_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const AppSectionHeader(
                title: 'Milestone checklist',
                subtitle: 'Check off each step when complete',
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                AppEmptyState(
                  icon: Icons.flag_outlined,
                  title: 'Define the first milestone',
                  message: 'Add a small, measurable step that moves this goal forward.',
                  actionLabel: 'Add milestone',
                  onAction: () => add(),
                ),
              for (final milestone in rows)
                Card(
                  child: CheckboxListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    title: Text(milestone['title'] as String),
                    value: milestone['done'] == 1,
                    onChanged: (v) => toggle(milestone['id'] as int, v ?? false),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
