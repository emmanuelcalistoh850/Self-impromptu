import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:open_filex/open_filex.dart';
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
          'relative_path':name,
          'progress':0.0,
          'current_page':0,
        });
      }catch(_){
        if(await destination.exists())await destination.delete();
        rethrow;
      }
      refresh();
    }catch(e){error(e);}
  }

  Future<void> openBook(String relativePath) async {
    try{
      final safeName=p.basename(relativePath);
      final file=File(p.join((await folder()).path,safeName));
      if(!await file.exists())throw StateError('The imported file is missing. Import it again or restore a backup.');
      final result=await OpenFilex.open(file.path);
      if(result.type!=ResultType.done)error(result.message);
    }catch(e){error(e);}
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
          TextField(controller:subject,decoration:const InputDecoration(labelText:'Subject / category (optional)')),
          TextFormField(controller:totalPages,keyboardType:TextInputType.number,
            decoration:const InputDecoration(labelText:'Total pages (optional)'),
            validator:(v){if((v??'').trim().isEmpty)return null;final n=int.tryParse(v!);return n==null||n<1?'Enter a positive page count':null;},
            onChanged:(v){
              final total=int.tryParse(v);
              final current=int.tryParse(currentPage.text)??0;
              if(total!=null&&total>0&&current<=total)set(()=>progress=current/total);
            }),
          TextFormField(controller:currentPage,keyboardType:TextInputType.number,
            decoration:const InputDecoration(labelText:'Current page'),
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
              'current_page':total==null?0:page,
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
  Widget build(BuildContext context)=>Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(
      onPressed:importBook,icon:const Icon(Icons.file_open),label:const Text('Import PDF / EPUB'))),
    Expanded(child:FutureBuilder<List<Map<String,Object?>>>(future:books,builder:(ctx,s){
      if(s.hasError)return Center(child:TextButton(onPressed:refresh,child:const Text('Could not load library — retry')));
      if(!s.hasData)return const Center(child:CircularProgressIndicator());
      if(s.data!.isEmpty)return const Center(child:Text('Your library is empty'));
      final groups=<String,List<Map<String,Object?>>>{};
      for(final book in s.data!){
        final subject=(book['subject'] as String? ?? '').trim();
        (groups[subject.isEmpty?'Uncategorized':subject]??=<Map<String,Object?>>[]).add(book);
      }
      return ListView(padding:const EdgeInsets.fromLTRB(12,0,12,12),children:[
        Card(child:ListTile(
          leading:const Icon(Icons.local_library_outlined),
          title:Text('${s.data!.length} books in your library'),
          subtitle:const Text('Files are stored locally on this device.'),
        )),
        for(final group in groups.entries) ...[
          Padding(padding:const EdgeInsets.fromLTRB(8,16,8,6),
            child:Text(group.key,style:Theme.of(context).textTheme.titleMedium)),
          for(final book in group.value)Card(child:ListTile(
            leading:Icon(book['format']=='pdf'?Icons.picture_as_pdf_outlined:Icons.menu_book_outlined),
            title:Text(book['title'] as String),
            subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              if((book['author'] as String? ?? '').trim().isNotEmpty)Text(book['author'] as String),
              Text((book['format'] as String).toUpperCase()),
              if((book['total_pages'] as int? ?? 0)>0)
                Text('${book['current_page']} / ${book['total_pages']} pages · ${((book['progress'] as num)*100).round()}%')
              else Text('${((book['progress'] as num)*100).round()}% complete'),
              LinearProgressIndicator(value:(book['progress'] as num).toDouble()),
            ]),
            isThreeLine:true,
            onTap:()=>openBook(book['relative_path'] as String),
            trailing:PopupMenuButton<String>(
              onSelected:(v){if(v=='edit')editBook(book);if(v=='open')openBook(book['relative_path'] as String);if(v=='remove')removeBook(book);},
              itemBuilder:(_)=>const [
                PopupMenuItem(value:'open',child:Text('Open file')),
                PopupMenuItem(value:'edit',child:Text('Edit details / progress')),
                PopupMenuItem(value:'remove',child:Text('Remove book')),
              ],
            ),
          )),
        ],
      ]);
    })),
  ]);
}
