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
  State<LibraryPage> createState() => _LibraryPageState();
}
class _LibraryPageState extends State<LibraryPage> {
  late Future<List<Map<String,Object?>>> books;
  @override
  void initState() { super.initState(); books = load(); }
  Future<List<Map<String,Object?>>> load() async =>
    (await AppDatabase.instance.database).query('books', orderBy:'title');
  void refresh() { if (mounted) setState(() => books = load()); }
  Future<Directory> folder() async {
    final d = Directory(p.join((await getApplicationDocumentsDirectory()).path,'library'));
    await d.create(recursive:true); return d;
  }
  void error(Object e) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));
  }
  Future<void> importBook() async {
    try {
      final result = await FilePicker.platform.pickFiles(type:FileType.custom, allowedExtensions:['pdf','epub']);
      if (result == null || result.files.single.path == null) return;
      final file = result.files.single;
      final name = '${DateTime.now().microsecondsSinceEpoch}.${file.extension!.toLowerCase()}';
      final dest = File(p.join((await folder()).path,name));
      await File(file.path!).copy(dest.path);
      try {
        await (await AppDatabase.instance.database).insert('books',{
          'title':p.basenameWithoutExtension(file.name), 'format':file.extension!.toLowerCase(),
          'relative_path':name,'progress':0.0,
        });
      } catch (_) { await dest.delete(); rethrow; }
      refresh();
    } catch(e) { error(e); }
  }
  Future<void> openBook(String name) async {
    try {
      final result = await OpenFilex.open(p.join((await folder()).path,p.basename(name)));
      if (result.type != ResultType.done) error(result.message);
    } catch(e) { error(e); }
  }
  Future<void> progress(int id, double initial) async {
    var value = initial;
    final ok = await showDialog<bool>(context:context, builder:(ctx) =>
      StatefulBuilder(builder:(ctx,update) => AlertDialog(
        title:const Text('Reading progress'),
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          Text('${(value*100).round()}%'),
          Slider(value:value, onChanged:(v) => update(() => value=v)),
        ]),
        actions:[TextButton(onPressed:() => Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:() => Navigator.pop(ctx,true),child:const Text('Save'))],
      )));
    if (ok == true) {
      try {
        await (await AppDatabase.instance.database).update('books',{'progress':value},where:'id = ?',whereArgs:[id]);
        refresh();
      } catch(e) { error(e); }
    }
  }
  @override
  Widget build(BuildContext context) => Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(onPressed:importBook,
      icon:const Icon(Icons.file_open),label:const Text('Import PDF / EPUB'))),
    Expanded(child:FutureBuilder<List<Map<String,Object?>>>(future:books,builder:(ctx,s) {
      if(s.hasError) return Center(child:TextButton(onPressed:refresh,child:const Text('Retry')));
      if(!s.hasData) return const Center(child:CircularProgressIndicator());
      if(s.data!.isEmpty) return const Center(child:Text('Your library is empty'));
      return ListView(children:[
        for(final b in s.data!) Card(child:ListTile(
          title:Text(b['title'] as String),
          subtitle:Text("${b['format']} · ${((b['progress'] as num)*100).round()}%"),
          onTap:() => openBook(b['relative_path'] as String),
          trailing:IconButton(icon:const Icon(Icons.edit),onPressed:() => progress(b['id'] as int,(b['progress'] as num).toDouble())),
        )),
      ]);
    })),
  ]);
}
