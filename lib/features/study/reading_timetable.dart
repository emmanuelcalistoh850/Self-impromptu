import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import '../../core/database/app_database.dart';
import '../library/book_progress_events.dart';

const readingCategories=<String>[
  'Quant','Civil Engineering','Electrical Engineering','Language','Religious Books',
  'Science','History','Geography','Sexuality','Life Skills','Manual Labour',
];

/// One category per calendar day; categories without unfinished books are skipped.
class ReadingTimetable extends StatefulWidget {
  const ReadingTimetable({super.key});
  @override
  State<ReadingTimetable> createState()=>_ReadingTimetableState();
}
class _ReadingTimetableState extends State<ReadingTimetable> {
  late Future<List<Map<String,Object?>>> books;
  int dailyTarget=15;
  DateTime rotationStart=DateTime(2026,12,28);
  static const rotationKey='study_rotation_start';
  static const targetKey='study_daily_target';
  static const targets=[5,10,15,20,25];

  Future<void> loadTarget() async {
    try {
      final db=await AppDatabase.instance.database;
      final rows=await db.query('settings',where:'key=?',whereArgs:[targetKey]);
      final value=rows.isEmpty?null:int.tryParse(rows.first['value'] as String);
      if(mounted&&targets.contains(value))setState(()=>dailyTarget=value!);
    } catch(e) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not load reading target: $e')));
    }
  }

  Future<void> changeTarget() async {
    final selected=await showDialog<int>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Daily reading target'),
      content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Pages per day; EPUB uses reflowed sections instead. Choose a sustainable target.'),
        for(final n in targets)ListTile(title:Text('$n per day'),trailing:n==dailyTarget?const Icon(Icons.check):null,onTap:()=>Navigator.pop(ctx,n)),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel'))],
    ));
    if(selected==null)return;
    try {
      final db=await AppDatabase.instance.database;
      await db.insert('settings',{'key':targetKey,'value':'$selected'},conflictAlgorithm:ConflictAlgorithm.replace);
      if(mounted)setState(()=>dailyTarget=selected);
    } catch(e) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save reading target: $e')));
    }
  }
  Future<void> loadRotationStart() async {
    try {
      final db=await AppDatabase.instance.database;
      final rows=await db.query('settings',where:'key=?',whereArgs:[rotationKey]);
      if(rows.isEmpty)return;
      final parsed=DateTime.tryParse(rows.first['value'] as String);
      if(parsed!=null&&mounted)setState(()=>rotationStart=DateTime(parsed.year,parsed.month,parsed.day));
    } catch(e) {
      debugPrint('Could not load study rotation anchor: $e');
    }
  }

  @override
  void initState(){super.initState();books=load();loadTarget();loadRotationStart();BookProgressEvents.changes.addListener(refresh);}
  @override
  void dispose(){BookProgressEvents.changes.removeListener(refresh);super.dispose();}
  Future<List<Map<String,Object?>>> load() async =>
    (await AppDatabase.instance.database).query('books',orderBy:'id ASC');
  void refresh(){if(mounted)setState(()=>books=load());}
  static const days=['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
  @override
  Widget build(BuildContext context)=>FutureBuilder<List<Map<String,Object?>>>(
    future:books,
    builder:(context,snapshot){
      if(snapshot.hasError)return TextButton(onPressed:refresh,child:const Text('Retry reading timetable'));
      if(!snapshot.hasData)return const LinearProgressIndicator();
      final groups=<String,List<Map<String,Object?>>>{};
      for(final b in snapshot.data!){
        if(b['in_study']!=1 || ((b['progress'] as num?)?.toDouble()??0)>=1)continue;
        final raw=(b['subject'] as String? ?? '').trim();
        final category=raw.isEmpty?'Uncategorised':raw;
        (groups[category]??=[]).add(b);
      }
      final categories=<String>[
        for(final c in readingCategories)if(groups.containsKey(c))c,
        ...groups.keys.where((c)=>!readingCategories.contains(c)),
      ];
      final now=DateTime.now();
      final today=DateTime.utc(now.year,now.month,now.day);
      // Re-enrolling a book resets the rotation anchor to that calendar day.
      final anchor=DateTime.utc(rotationStart.year,rotationStart.month,rotationStart.day);
      final offset=today.difference(anchor).inDays;
      return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Reading timetable',style:Theme.of(context).textTheme.titleLarge),
          Text('Daily target: $dailyTarget pages or sections · one category per day'),
          Text('Progress is cumulative. If you read beyond today’s target, the next range starts after your latest saved page; extra reading is never discarded.',style:Theme.of(context).textTheme.bodySmall),
          TextButton.icon(onPressed:changeTarget,icon:const Icon(Icons.tune),label:const Text('Adjust daily target')),
          const SizedBox(height:12),
          if(categories.isEmpty)
            const Text('Add an unfinished archive book to Study to generate your timetable.')
          else
            for(var i=0;i<7;i++) ...[
              Builder(builder:(context){
                final date=today.add(Duration(days:i));
                final dayOffset=offset+i;
                final category=categories[dayOffset%categories.length];
                final categoryBooks=groups[category]!;
                // Rotate unfinished books on each visit to this category.
                final visit=dayOffset~/categories.length;
                final book=categoryBooks[visit%categoryBooks.length];
                final current=(book['current_page'] as num?)?.toInt()??0;
                final total=(book['total_pages'] as num?)?.toInt();
                final end=total==null?current+dailyTarget:(current+dailyTarget).clamp(0,total);
                final start=current+1;
                final unit=book['format']=='epub'?'sections':'pages';
                return ListTile(
                  contentPadding:EdgeInsets.zero,
                  leading:CircleAvatar(child:Text('${date.day}')),
                  title:Text('${days[date.weekday-1]} · $category'),
                  subtitle:Text('${book['title']} · $start–$end ($unit target) · saved through $current'),
                  trailing:i==0?const Icon(Icons.today):null,
                );
              }),
            ],
        ],
      )));
    },
  );
}
