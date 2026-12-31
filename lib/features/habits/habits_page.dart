import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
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

int habitMonthlyTarget(int daysPerWeek)=>((daysPerWeek.clamp(1,7))*30/7).round();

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

  Future<void> editHabit([Map<String,Object?>? existing]) async {
    final title=TextEditingController(text:existing?['title'] as String? ?? '');
    int target=(existing?['target_days_per_week'] as num?)?.toInt()??7;
    final key=GlobalKey<FormState>();
    final result=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
      title:Text(existing==null?'New daily habit':'Edit habit'),
      content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextFormField(
          controller:title,
          autofocus:existing==null,
          decoration:const InputDecoration(labelText:'Habit name'),
          validator:(v)=>(v??'').trim().isEmpty?'Enter a name':null,
        ),
        DropdownButtonFormField<int>(
          initialValue:target,
          decoration:const InputDecoration(labelText:'Weekly target'),
          items:[for(var n=1;n<=7;n++)DropdownMenuItem(value:n,child:Text('$n days per week'))],
          onChanged:(v){if(v!=null)set(()=>target=v);},
        ),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save')),
      ],
    )));
    if(result==true){
      try{
        final db=await AppDatabase.instance.database;
        if(existing==null){
          await db.insert('habits',{
            'title':title.text.trim(),
            'frequency':'daily',
            'target_days_per_week':target,
            'archived':0,
          });
        }else{
          // UPDATE preserves the existing habit_logs rows and streak history.
          await db.update('habits',{
            'title':title.text.trim(),
            'target_days_per_week':target,
          },where:'id=?',whereArgs:[existing['id']]);
        }
        refresh();
      }catch(e){error(e);}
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
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String,Object?>>>(
      future: habits,
      builder: (ctx, snapshot) {
        if (snapshot.hasError) {
          return AppErrorState(
            message: 'Your habits could not be loaded. Existing check-ins are safe.',
            onRetry: refresh,
          );
        }
        if (!snapshot.hasData) return const AppLoadingState();
        final rows = snapshot.data!;
        final done = rows.where((r) => r['done'] == 1).length;
        final activeStreaks = rows.where((r) => (r['streak'] as num? ?? 0) > 0).length;
        final progress = rows.isEmpty ? 0.0 : done / rows.length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            const AppPageHeader(
              eyebrow: 'DAILY ROUTINES',
              title: 'Habits',
              subtitle: 'Small repeatable actions build long-term consistency.',
              icon: Icons.check_circle_rounded,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppMetricCard(
                    label: 'Completed today',
                    value: '$done / \${rows.length}',
                    icon: Icons.task_alt_rounded,
                    accent: Theme.of(context).colorScheme.tertiary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppMetricCard(
                    label: 'Active streaks',
                    value: '$activeStreaks',
                    icon: Icons.local_fire_department_rounded,
                    accent: AppTheme.red,
                  ),
                ),
              ],
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text("Today's completion",
                              style: Theme.of(context).textTheme.titleSmall),
                        ),
                        Text(
                          '\${(progress * 100).round()}%',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(value: progress, minHeight: 8),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AppSectionHeader(
              title: 'Your habits',
              subtitle: 'Check off each habit when it is done',
              action: FilledButton.icon(
                onPressed: () => editHabit(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
            ),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              AppEmptyState(
                icon: Icons.repeat_rounded,
                title: 'Start with one habit',
                message: 'Create a daily or weekly habit. Your check-ins and streak history stay on this device.',
                actionLabel: 'Add a habit',
                onAction: () => editHabit(),
              ),
            for (final r in rows)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: r['done'] == 1,
                            onChanged: (v) => toggle(r['id'] as int, v ?? false),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r['title'] as String,
                                    style: Theme.of(context).textTheme.titleSmall),
                                const SizedBox(height: 3),
                                Text(
                                  'Target: \${r['target_days_per_week']} days per week',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Habit actions',
                            onSelected: (v) {
                              if (v == 'edit') editHabit(r);
                              if (v == 'archive') archive(r['id'] as int);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit habit / target')),
                              PopupMenuItem(value: 'archive', child: Text('Archive')),
                            ],
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 46, right: 6, top: 3),
                        child: Row(
                          children: [
                            AppStatusChip(
                              label: '\${r['streak']} day streak',
                              status: 'high',
                            ),
                            const Spacer(),
                            Flexible(
                              child: Text(
                                '7d: \${r['week_done']}/\${r['target_days_per_week']} · 30d: \${r['month_done']}/\${habitMonthlyTarget((r['target_days_per_week'] as num).toInt())}',
                                maxLines: 2,
                                textAlign: TextAlign.end,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
