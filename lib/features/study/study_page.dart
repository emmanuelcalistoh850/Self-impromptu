import 'package:flutter/material.dart';

import '../../core/widgets/app_widgets.dart';
import 'reading_timetable.dart';
import 'study_books.dart';
import '../../core/database/app_database.dart';
import '../../core/notifications/notification_service.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key});
  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  late Future<List<Map<String,Object?>>> sessions;
  int timetableRevision=0;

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
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String,Object?>>>(
      future: sessions,
      builder: (ctx, snapshot) {
        if (snapshot.hasError) {
          return AppErrorState(
            message: 'Study sessions could not be loaded. Your saved data is unchanged.',
            onRetry: refresh,
          );
        }
        if (!snapshot.hasData) return const AppLoadingState();
        final rows = snapshot.data!;
        final planned = rows.where((r) => r['status'] == 'planned').length;
        final completed = rows.where((r) => r['status'] == 'completed').length;
        final actualMinutes = rows.fold<int>(
          0,
          (sum, r) => sum + (r['status'] == 'completed' ? ((r['actual_minutes'] as num?)?.toInt() ?? 0) : 0),
        );
        final now = DateTime.now();
        final weekStart = DateTime(now.year, now.month, now.day - now.weekday + 1);
        final weekEnd = DateTime(now.year, now.month, now.day - now.weekday + 8);
        final weekCompleted = rows.where((r) {
          if (r['status'] != 'completed' || r['completed_at'] is! String) return false;
          final date = DateTime.tryParse(r['completed_at'] as String)?.toLocal();
          return date != null && !date.isBefore(weekStart) && date.isBefore(weekEnd);
        }).toList();
        final weekMinutes = weekCompleted.fold<int>(0,
          (sum, r) => sum + ((r['actual_minutes'] as num?)?.toInt() ?? 0));
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            const AppPageHeader(
              eyebrow: 'LEARN',
              title: 'Study planner',
              subtitle: 'Plan focused sessions and measure the time you actually study.',
              icon: Icons.school_rounded,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppMetricCard(
                    label: 'Planned sessions',
                    value: '$planned',
                    icon: Icons.event_note_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppMetricCard(
                    label: 'Completed',
                    value: '$completed',
                    icon: Icons.check_circle_outline_rounded,
                    accent: Theme.of(context).colorScheme.tertiary,
                  ),
                ),
              ],
            ),
            if (actualMinutes > 0) ...[
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Recorded study time: $actualMinutes actual minutes',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('This week', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text('${weekCompleted.length} sessions completed · $weekMinutes actual minutes'),
                    const SizedBox(height: 4),
                    Text('Monday–Sunday · based on completion date',
                      style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            StudyBooks(onChanged:(){if(mounted)setState(()=>timetableRevision++);}),
            const SizedBox(height:12),
            ReadingTimetable(key:ValueKey(timetableRevision)),
            const SizedBox(height: 18),
            AppSectionHeader(
              title: 'Study sessions',
              subtitle: '${rows.length} sessions saved on this device',
              action: FilledButton.icon(
                onPressed: () => editSession(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
            ),
            const SizedBox(height: 10),
            if (rows.isEmpty)
              AppEmptyState(
                icon: Icons.menu_book_rounded,
                title: 'No study sessions yet',
                message: 'Add your first session to start building a consistent study routine.',
                actionLabel: 'Schedule session',
                onAction: () => editSession(),
              ),
            for (final item in rows) ...[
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
                              item['title'] as String,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          AppStatusChip(
                            label: (item['status'] as String? ?? 'planned'),
                            status: item['status'] as String?,
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Session actions',
                            onSelected: (v) {
                              if (v == 'edit') editSession(item);
                              if (v == 'complete') complete(item);
                              if (v == 'reopen') reopen(item['id'] as int);
                              if (v == 'delete') remove(item['id'] as int);
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(value: 'edit', child: Text('Edit session')),
                              if (item['status'] == 'planned')
                                const PopupMenuItem(value: 'complete', child: Text('Mark complete')),
                              if (item['status'] == 'completed')
                                const PopupMenuItem(value: 'reopen', child: Text('Reopen')),
                              const PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        (item['subject'] as String? ?? '').trim().isEmpty
                            ? 'General study' : item['subject'] as String,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 14,
                        runSpacing: 7,
                        children: [
                          _StudyMeta(
                            icon: Icons.calendar_today_outlined,
                            label: DateTime.parse(item['starts_at'] as String)
                                .toLocal().toString().substring(0, 16),
                          ),
                          _StudyMeta(
                            icon: Icons.timer_outlined,
                            label: '${DateTime.parse(item['ends_at'] as String).difference(DateTime.parse(item['starts_at'] as String)).inMinutes} planned min',
                          ),
                          if (item['actual_minutes'] != null)
                            _StudyMeta(
                              icon: Icons.check_circle_outline,
                              label: '${item['actual_minutes']} actual min',
                            ),
                        ],
                      ),
                      if ((item['notes'] as String? ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(item['notes'] as String,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
 
class _StudyMeta extends StatelessWidget {
  const _StudyMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
