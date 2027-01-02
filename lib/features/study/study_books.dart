import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';
import '../library/book_reader.dart';
import '../library/book_progress_events.dart';

/// Membership is independent of the archive and of reading progress.
class StudyBooks extends StatefulWidget {
  const StudyBooks({super.key,this.onChanged});
  final VoidCallback? onChanged;
  @override
  State<StudyBooks> createState()=>_StudyBooksState();
}
class _StudyBooksState extends State<StudyBooks> {
  late Future<List<Map<String,Object?>>> books;
  Future<List<Map<String,Object?>>> load() async =>
    (await AppDatabase.instance.database).query('books',orderBy:'subject,title');
  @override
  void initState(){super.initState();books=load();BookProgressEvents.changes.addListener(_onBooksChanged);}
  void _onBooksChanged(){refresh();widget.onChanged?.call();}
  @override
  void dispose(){BookProgressEvents.changes.removeListener(_onBooksChanged);super.dispose();}
  void refresh(){if(mounted)setState(()=>books=load());}
  Future<void> membership(Map<String,Object?> book,bool active) async {
    try {
      await (await AppDatabase.instance.database).update('books',{'in_study':active?1:0},
        where:'id=?',whereArgs:[book['id']]);
      refresh();
      widget.onChanged?.call();
      BookProgressEvents.notifyChanged();
    } catch(e) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not update Study: $e')));
    }
  }
  Future<void> choose(List<Map<String,Object?>> rows) async {
    final available=rows.where((b)=>b['in_study']!=1).toList();
    final selected=await showDialog<Map<String,Object?>>(context:context,builder:(ctx)=>
      AlertDialog(title:const Text('Add from archive'),
        content:SizedBox(width:420,child:available.isEmpty
          ?const Text('No archive books available. Import a book in the library first.')
          :ListView(shrinkWrap:true,children:[
            for(final book in available)
              ListTile(title:Text(book['title'] as String),
                subtitle:Text((book['subject'] as String? ?? '').trim().isEmpty?'Uncategorised':book['subject'] as String),
                onTap:()=>Navigator.pop(ctx,book)),
          ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]));
    if(selected!=null)await membership(selected,true);
  }
  Future<void> open(Map<String,Object?> book) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>BookReader(book:book)));
    refresh();
    widget.onChanged?.call();
  }
  @override
  Widget build(BuildContext context)=>FutureBuilder<List<Map<String,Object?>>>(
    future:books,builder:(context,snapshot){
      if(snapshot.hasError)return TextButton(onPressed:refresh,child:const Text('Retry study books'));
      if(!snapshot.hasData)return const LinearProgressIndicator();
      final rows=snapshot.data!;
      final active=rows.where((b)=>b['in_study']==1).toList();
      return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Expanded(child:Text('Study books',style:Theme.of(context).textTheme.titleLarge)),
            IconButton(tooltip:'Add from archive',onPressed:()=>choose(rows),icon:const Icon(Icons.add_circle_outline))]),
          const Text('Removing from Study keeps the book and progress in the archive.'),
          if(active.isEmpty)const Padding(padding:EdgeInsets.all(12),child:Text('No books in Study yet.')),
          for(final book in active)
            Builder(builder:(context){
              final progress=((book['progress'] as num?)?.toDouble()??0).clamp(0.0,1.0);
              final total=(book['total_pages'] as num?)?.toInt();
              final current=(book['current_page'] as num?)?.toInt()??0;
              final unit=book['format']=='epub'?'Section':'Page';
              return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                ListTile(contentPadding:EdgeInsets.zero,title:Text(book['title'] as String),
                  subtitle:Text('${(progress*100).round()}%${total==null?'':' · $unit $current of $total'}'),
                  onTap:()=>open(book),
                  trailing:IconButton(tooltip:'Remove from Study',icon:const Icon(Icons.remove_circle_outline),
                    onPressed:()async{
                      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
                        title:const Text('Remove from Study?'),
                        content:const Text('The book and reading progress remain in the archive.'),
                        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
                          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Remove'))]));
                      if(ok==true)await membership(book,false);
                    })),
                LinearProgressIndicator(value:progress.toDouble()),
              ]);
            }),
        ])));
    });
}
