import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';

const readingCategories=<String>[
  'Quant','Civil Engineering','Electrical Engineering','Language','Religious Books',
  'Science','History','Geography','Sexuality',
];

/// One category per calendar day; categories without unfinished books are skipped.
class ReadingTimetable extends StatefulWidget {
  const ReadingTimetable({super.key});
  @override
  State<ReadingTimetable> createState()=>_ReadingTimetableState();
}
class _ReadingTimetableState extends State<ReadingTimetable> {
  late Future<List<Map<String,Object?>>> books;
  @override
  void initState(){super.initState();books=load();}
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
      // Monday 28 December 2026 anchors a continuous rotation across weeks.
      final offset=today.difference(DateTime.utc(2026,12,28)).inDays;
      return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Reading timetable',style:Theme.of(context).textTheme.titleLarge),
          const Text('Up to 10 pages or sections per day · one category per day'),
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
                final end=total==null?current+10:(current+10).clamp(0,total);
                final unit=book['format']=='epub'?'sections':'pages';
                return ListTile(
                  contentPadding:EdgeInsets.zero,
                  leading:CircleAvatar(child:Text('${date.day}')),
                  title:Text('${days[date.weekday-1]} · $category'),
                  subtitle:Text('${book['title']} · ${current==0?1:current+1}–$end ($unit target)'),
                  trailing:i==0?const Icon(Icons.today):null,
                );
              }),
            ],
        ],
      )));
    },
  );
}
