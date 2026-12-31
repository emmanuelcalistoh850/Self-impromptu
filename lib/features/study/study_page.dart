import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key});
  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  late Future<List<Map<String, Object?>>> sessions;
  @override
  void initState() { super.initState(); sessions = load(); }
  Future<List<Map<String, Object?>>> load() async =>
    (await AppDatabase.instance.database).query('study_sessions', orderBy: 'starts_at DESC');
  void refresh() { if (mounted) setState(() => sessions = load()); }

  Future<void> add() async {
    final title = TextEditingController();
    final subject = TextEditingController();
    var start = DateTime.now();
    var duration = 60;
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (ctx, update) => AlertDialog(
        title: const Text('Schedule study'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Session title')),
          TextField(controller: subject, decoration: const InputDecoration(labelText: 'Subject')),
          TextButton(onPressed: () async {
            final d = await showDatePicker(context: ctx, initialDate: start,
              firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (d == null || !ctx.mounted) return;
            final t = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(start));
            if (t != null) update(() => start = DateTime(d.year,d.month,d.day,t.hour,t.minute));
          }, child: Text('Start: ${start.toLocal()}'.split('.').first)),
          DropdownButton<int>(value: duration, items: [
            for (final n in [15,30,45,60,90,120]) DropdownMenuItem(value:n, child: Text('$n minutes'))
          ], onChanged: (v) { if (v != null) update(() => duration = v); }),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (title.text.trim().isNotEmpty) Navigator.pop(ctx,true);
          }, child: const Text('Save')),
        ],
      )));
    if (ok == true) {
      try {
        await (await AppDatabase.instance.database).insert('study_sessions', {
          'title':title.text.trim(), 'subject':subject.text.trim(),
          'starts_at':start.toUtc().toIso8601String(),
          'ends_at':start.add(Duration(minutes:duration)).toUtc().toIso8601String(),
          'status':'planned',
        });
        refresh();
      } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e'))); }
    }
    title.dispose(); subject.dispose();
  }

  Future<void> complete(int id) async {
    await (await AppDatabase.instance.database).update('study_sessions', {'status':'completed'}, where:'id = ?', whereArgs:[id]);
    refresh();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(12), child: FilledButton.icon(
      onPressed:add, icon:const Icon(Icons.add), label:const Text('Schedule session'))),
    Expanded(child: FutureBuilder<List<Map<String,Object?>>>(future:sessions, builder:(ctx,s) {
      if (s.hasError) return Center(child: TextButton(onPressed:refresh, child:const Text('Load failed — retry')));
      if (!s.hasData) return const Center(child:CircularProgressIndicator());
      if (s.data!.isEmpty) return const Center(child:Text('No study sessions yet'));
      return ListView(children:[
        for (final item in s.data!) Card(child:ListTile(
          title:Text(item['title'] as String),
          subtitle:Text("${item['subject']} · ${DateTime.parse(item['starts_at'] as String).toLocal().toString().split('.').first} · ${item['status']}"),
          trailing:item['status']=='planned' ? IconButton(icon:const Icon(Icons.check), onPressed:() => complete(item['id'] as int)) : null,
        )),
      ]);
    })),
  ]);
}
