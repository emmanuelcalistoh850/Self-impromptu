import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import '../../core/widgets/app_widgets.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'book_reader.dart';
import '../study/study_catalogue.dart';
import '../study/reading_timetable.dart' show readingCategories;
import '../../core/database/app_database.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState()=>_LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late Future<List<Map<String,Object?>>> books;

  @override
  void initState(){super.initState();books=load();}

  Future<List<Map<String,Object?>>> load() async =>
    (await AppDatabase.instance.database).query('books',orderBy:'subject,title');

  void refresh(){if(mounted)setState(()=>books=load());}

  Future<Directory> folder() async {
    final directory=Directory(p.join((await getApplicationDocumentsDirectory()).path,'library'));
    await directory.create(recursive:true);
    return directory;
  }

  void error(Object e){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Library action failed: $e')));
  }

  Future<void> importBook() async {
    try{
      final category=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Choose archive category'),
        content:DropdownButtonFormField<String>(
          value:readingCategories.first,
          decoration:const InputDecoration(labelText:'Book category'),
          items:[for(final item in readingCategories)DropdownMenuItem(value:item,child:Text(item))],
          onChanged:(value){if(value!=null)Navigator.pop(ctx,value);},
        ),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel'))],
      ));
      if(category==null)return;
      final result=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['pdf','epub']);
      if(result==null||result.files.isEmpty||result.files.single.path==null)return;
      final file=result.files.single;
      final extension=(file.extension??p.extension(file.name).replaceFirst('.','')).toLowerCase();
      if(!['pdf','epub'].contains(extension))throw StateError('Only PDF and EPUB files are supported.');
      final name='${DateTime.now().microsecondsSinceEpoch}.$extension';
      final destination=File(p.join((await folder()).path,name));
      await File(file.path!).copy(destination.path);
      try{
        await (await AppDatabase.instance.database).insert('books',{
          'title':p.basenameWithoutExtension(file.name),
          'format':extension,
          'subject':category,
          'relative_path':name,
          'progress':0.0,
          'in_study':0,
          'current_page':0,
        });
      }catch(_){
        if(await destination.exists())await destination.delete();
        rethrow;
      }
      refresh();
      if(mounted){
        final rows=await load();
        final added=rows.where((b)=>b['relative_path']==name);
        if(added.isNotEmpty&&mounted)await editBook(added.first);
      }
    }catch(e){error(e);}
  }

  Future<void> openBook(Map<String,Object?> book) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder:(_)=>BookReader(book:book),
    ));
    refresh();
  }

  Future<void> editBook(Map<String,Object?> book) async {
    final title=TextEditingController(text:book['title'] as String? ?? '');
    final author=TextEditingController(text:book['author'] as String? ?? '');
    final subject=TextEditingController(text:book['subject'] as String? ?? '');
    final totalPages=TextEditingController(text:book['total_pages']?.toString() ?? '');
    final currentPage=TextEditingController(text:book['current_page']?.toString() ?? '0');
    var progress=(book['progress'] as num?)?.toDouble() ?? 0;
    final key=GlobalKey<FormState>();

    final values=await showDialog<Map<String,Object?>>(context:context,builder:(ctx)=>
      StatefulBuilder(builder:(ctx,set)=>AlertDialog(
        title:const Text('Book details & progress'),
        content:SingleChildScrollView(child:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
          TextFormField(controller:title,decoration:const InputDecoration(labelText:'Title'),
            validator:(v)=>(v??'').trim().isEmpty?'Enter a title':null),
          TextField(controller:author,decoration:const InputDecoration(labelText:'Author (optional)')),
          DropdownButtonFormField<String>(
            value: readingCategories.contains(subject.text)?subject.text:null,
            decoration:const InputDecoration(labelText:'Reading category'),
            items:[for(final category in readingCategories) DropdownMenuItem(value:category,child:Text(category))],
            onChanged:(v){if(v!=null)subject.text=v;},
          ),
          TextField(controller:subject,decoration:const InputDecoration(labelText:'Category (custom categories allowed)')),
          TextFormField(controller:totalPages,keyboardType:TextInputType.number,
            decoration:InputDecoration(labelText:book['format']=='epub'?'Total sections (optional)':'Total pages (optional)'),
            validator:(v){if((v??'').trim().isEmpty)return null;final n=int.tryParse(v!);return n==null||n<1?'Enter a positive page count':null;},
            onChanged:(v){
              final total=int.tryParse(v);
              final current=int.tryParse(currentPage.text)??0;
              if(total!=null&&total>0&&current<=total)set(()=>progress=current/total);
            }),
          TextFormField(controller:currentPage,keyboardType:TextInputType.number,
            decoration:InputDecoration(labelText:book['format']=='epub'?'Current section':'Current page'),
            validator:(v){
              final n=int.tryParse(v??'');
              if(n==null||n<0)return 'Enter a non-negative page number';
              final total=int.tryParse(totalPages.text);
              if(total!=null&&n>total)return 'Current page cannot exceed total pages';
              return null;
            },
            onChanged:(v){
              final page=int.tryParse(v);
              final total=int.tryParse(totalPages.text);
              if(page!=null&&total!=null&&total>0&&page<=total)set(()=>progress=page/total);
            }),
          const SizedBox(height:8),
          Text('Reading progress: ${(progress*100).round()}%'),
          Slider(value:progress.clamp(0.0,1.0).toDouble(),onChanged:(v){
            set(()=>progress=v);
            final total=int.tryParse(totalPages.text);
            if(total!=null&&total>0)currentPage.text=(v*total).round().toString();
          }),
          Text('File format: ${book['format']}'),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
          FilledButton(onPressed:(){
            if(!key.currentState!.validate())return;
            final total=int.tryParse(totalPages.text.trim());
            final page=int.parse(currentPage.text.trim());
            final value=total!=null&&total>0?page/total:progress;
            Navigator.pop(ctx,{
              'title':title.text.trim(),
              'author':author.text.trim(),
              'subject':subject.text.trim(),
              'total_pages':total,
              'current_page':page,
              'progress':value,
            });
          },child:const Text('Save')),
        ],
      )));
    title.dispose();author.dispose();subject.dispose();totalPages.dispose();currentPage.dispose();
    if(values==null)return;
    try{
      await (await AppDatabase.instance.database).update('books',values,where:'id=?',whereArgs:[book['id']]);
      refresh();
    }catch(e){error(e);}
  }

  Future<void> setStudy(Map<String,Object?> book, bool active) async {
    try {
      final db=await AppDatabase.instance.database;
      await db.transaction((txn) async {
        await txn.update('books', {'in_study':active?1:0},where:'id=?',whereArgs:[book['id']]);
        if(active){
          // Start a fresh deterministic rotation whenever a book enters Study.
          await txn.insert('settings',{'key':'study_rotation_start','value':DateTime.now().toIso8601String().substring(0,10)},
            conflictAlgorithm:ConflictAlgorithm.replace);
        }
      });
      refresh();
    } catch(e){error(e);}
  }

  Future<void> removeBook(Map<String,Object?> book) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Remove book?'),
      content:const Text('This removes the library record and the private copy of the imported file from this device.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Remove')),
      ],
    ));
    if(ok!=true)return;
    try{
      final db=await AppDatabase.instance.database;
      final directory=await folder();
      final file=File(p.join(directory.path,p.basename(book['relative_path'] as String)));
      await db.delete('books',where:'id=?',whereArgs:[book['id']]);
      if(await file.exists())await file.delete();
      refresh();
    }catch(e){error(e);}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String,Object?>>>(
      future: books,
      builder: (ctx, snapshot) {
        if (snapshot.hasError) {
          return AppErrorState(
            message: 'Your reading library could not be loaded.',
            onRetry: refresh,
          );
        }
        if (!snapshot.hasData) return const AppLoadingState();
        final rows = snapshot.data!;
        final groups = <String, List<Map<String,Object?>>>{};
        for (final book in rows) {
          final subject = (book['subject'] as String? ?? '').trim();
          (groups[subject.isEmpty ? 'Uncategorised' : subject] ??= [])
              .add(book);
        }
        final reading = rows.where((b) =>
            (b['progress'] as num? ?? 0) > 0 &&
            (b['progress'] as num? ?? 0) < 1).length;
        final finished = rows.where((b) =>
            (b['progress'] as num? ?? 0) >= 1).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            const AppPageHeader(
              eyebrow: 'READ & LEARN',
              title: 'Book archive',
              subtitle: 'All saved books, organised by category. Add books to Study separately.',
              icon: Icons.local_library_rounded,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppMetricCard(
                    label: 'Books saved',
                    value: '${rows.length}',
                    icon: Icons.library_books_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppMetricCard(
                    label: 'In progress',
                    value: '$reading',
                    icon: Icons.auto_stories_outlined,
                    accent: Theme.of(context).colorScheme.tertiary,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 3, 2, 13),
              child: Text(
                '$finished completed · Files stay on this device for offline reading.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const StudyCataloguePage(),
              )),
              icon: const Icon(Icons.travel_explore_rounded),
              label: const Text('Browse free study catalogue'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: importBook,
              icon: const Icon(Icons.file_open_rounded),
              label: const Text('Import PDF / EPUB'),
            ),
            const SizedBox(height: 18),
            if (rows.isEmpty)
              AppEmptyState(
                icon: Icons.menu_book_rounded,
                title: 'Your library is empty',
                message: 'Import a PDF or EPUB. Your files and reading progress are stored locally.',
                actionLabel: 'Import a book',
                onAction: importBook,
              ),
            const AppSectionHeader(title: 'Reading categories', subtitle: 'Only categories with unfinished books enter the timetable.'),
            for (final category in readingCategories)
              ListTile(leading: const Icon(Icons.category_outlined), title: Text(category), subtitle: Text('${groups[category]?.length ?? 0} books')),
            for (final group in groups.entries) ...[
              AppSectionHeader(
                title: group.key,
                subtitle: '${group.value.length} ${group.value.length == 1 ? 'book' : 'books'}',
              ),
              const SizedBox(height: 7),
              for (final book in group.value)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => openBook(book),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  book['format'] == 'pdf'
                                      ? Icons.picture_as_pdf_outlined
                                      : Icons.menu_book_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(book['title'] as String,
                                        style: Theme.of(context).textTheme.titleSmall),
                                    if ((book['author'] as String? ?? '').trim().isNotEmpty)
                                      Text(book['author'] as String,
                                          style: Theme.of(context).textTheme.bodySmall),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Book actions',
                                onSelected: (v) {
                                  if (v == 'edit') editBook(book);
                                  if (v == 'open') openBook(book);
                                  if (v == 'study') setStudy(book,book['in_study']!=1);
                                  if (v == 'remove') removeBook(book);
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(value: 'open', child: Text('Open file')),
                                  PopupMenuItem(value:'study',child:Text(book['in_study']==1?'Remove from Study':'Add to Study')),
                                  const PopupMenuItem(value: 'edit', child: Text('Edit details / progress')),
                                  const PopupMenuItem(value: 'remove', child: Text('Delete from archive')),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              AppStatusChip(label: (book['format'] as String).toUpperCase()),
                              const SizedBox(width:6),
                              if(book['in_study']==1) const AppStatusChip(label:'In Study'),
                              const Spacer(),
                              Text(
                                (book['total_pages'] as int? ?? 0) > 0
                                    ? '${((book['progress'] as num)*100).round()}% · ${book['format']=='epub'?'Section':'Page'} ${book['current_page']} of ${book['total_pages']}'
                                    : '${((book['progress'] as num) * 100).round()}% complete',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: ((book['progress'] as num? ?? 0).toDouble())
                                  .clamp(0.0, 1.0).toDouble(),
                              minHeight: 6,
                            ),
                          ),
                          if(book['in_study']!=1)
                            Align(
                              alignment:Alignment.centerRight,
                              child:TextButton.icon(
                                onPressed:()=>setStudy(book,true),
                                icon:const Icon(Icons.playlist_add_rounded),
                                label:const Text('Add to Study & reset timetable'),
                              ),
                            ),
                        ],
                      ),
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
