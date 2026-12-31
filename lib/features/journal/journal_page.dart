import 'package:flutter/material.dart';

import '../../core/widgets/app_widgets.dart';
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Personal journal')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => edit(),
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('New entry'),
      ),
      body: FutureBuilder<List<Map<String,Object?>>>(
        future: entries,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorState(
              message: 'Journal entries could not be loaded. Your saved reflections are unchanged.',
              onRetry: refresh,
            );
          }
          if (!snapshot.hasData) return const AppLoadingState();
          final rows = snapshot.data!;
          final moods = rows.where((r) => r['mood'] != null).toList();
          final averageMood = moods.isEmpty
              ? null
              : moods.fold<int>(0, (sum, r) => sum + (r['mood'] as num).toInt()) /
                  moods.length;
          final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
          final recent = rows.where((r) {
            final date = DateTime.tryParse(r['date'] as String? ?? '');
            return date != null && !date.isBefore(sevenDaysAgo);
          }).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
            children: [
              const AppPageHeader(
                eyebrow: 'REFLECT & RESET',
                title: 'Daily reflections',
                subtitle: 'Capture what happened, what you learned and what comes next.',
                icon: Icons.edit_note_rounded,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppMetricCard(
                      label: 'Total entries',
                      value: '${rows.length}',
                      icon: Icons.book_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppMetricCard(
                      label: 'Last 7 days',
                      value: '$recent',
                      icon: Icons.calendar_today_outlined,
                      accent: Theme.of(context).colorScheme.tertiary,
                    ),
                  ),
                ],
              ),
              if (averageMood != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(3, 3, 3, 14),
                  child: Text(
                    'Average recorded mood: ${averageMood.toStringAsFixed(1)} / 5',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const AppSectionHeader(
                title: 'Your reflections',
                subtitle: 'Tap an entry to review or edit it',
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                AppEmptyState(
                  icon: Icons.auto_stories_outlined,
                  title: 'Make your first reflection',
                  message: 'Write a short review of your day, record a lesson or set an intention for tomorrow.',
                  actionLabel: 'Write an entry',
                  onAction: () => edit(),
                ),
              for (final e in rows)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => edit(e),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(e['date'] as String,
                                    style: Theme.of(context).textTheme.titleSmall),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Journal entry actions',
                                onSelected: (v) {
                                  if (v == 'edit') edit(e);
                                  if (v == 'delete') remove(e);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'edit', child: Text('Edit entry')),
                                  PopupMenuItem(value: 'delete', child: Text('Delete entry')),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            (e['content'] as String).trim().isEmpty
                                ? 'Reflection entry'
                                : e['content'] as String,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          if (e['mood'] != null || e['productivity'] != null) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 7,
                              runSpacing: 6,
                              children: [
                                if (e['mood'] != null)
                                  AppStatusChip(
                                    label: 'Mood ${e['mood']} / 5',
                                    status: 'active',
                                  ),
                                if (e['productivity'] != null)
                                  AppStatusChip(
                                    label: 'Productivity ${e['productivity']} / 5',
                                  ),
                              ],
                            ),
                          ],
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
