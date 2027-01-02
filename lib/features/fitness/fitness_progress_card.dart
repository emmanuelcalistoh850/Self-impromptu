import 'package:flutter/material.dart';
import 'fitness_progress_repository.dart';

class FitnessProgressCard extends StatefulWidget {
  const FitnessProgressCard({super.key});
  @override State<FitnessProgressCard> createState()=>_FitnessProgressCardState();
}
class _FitnessProgressCardState extends State<FitnessProgressCard>{
  final repo=FitnessProgressRepository();
  late Future<List<Map<String,Object?>>> measurements;
  late Future<List<Map<String,Object?>>> benchmarks;
  static const labels={'pushups_max':'Maximum clean push-ups','plank_seconds':'Plank hold','squat_60s_reps':'Squats in 60 seconds','combat_rounds':'Completed conditioning rounds'};
  @override void initState(){super.initState();_reload();}
  void _reload(){measurements=repo.measurements();benchmarks=repo.benchmarks();}
  void _refresh(){if(mounted)setState(_reload);}
  String _error(Object e)=>e.toString().replaceFirst('Bad state: ','').replaceFirst('Invalid argument(s): ','');
  Future<void> _measurement({String key='body_weight',Map<String,Object?>? row}) async {
    final form=GlobalKey<FormState>();final value=TextEditingController(text:row?['value']?.toString()??'');
    final notes=TextEditingController(text:row?['notes'] as String? ?? '');
    final selected=row?['measurement_key'] as String? ?? key;
    var date=row==null?DateTime.now():DateTime.parse(row['recorded_date'] as String);
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:Text(row==null?(selected=='body_weight'?'Log weekly weight':'Log waist measurement'):'Edit measurement'),
      content:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextFormField(controller:value,keyboardType:const TextInputType.numberWithOptions(decimal:true),
          decoration:InputDecoration(labelText:selected=='body_weight'?'Weight (kg)':'Waist (cm)'),
          validator:(v)=>FitnessProgressRepository.validateMeasurement(selected,double.tryParse((v??'').trim()))),
        TextButton(onPressed:()async{final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2000),lastDate:DateTime.now());if(d!=null&&ctx.mounted)update(()=>date=d);},child:Text('Date: ${FitnessProgressRepository.dateKey(date)}')),
        TextFormField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Notes (optional)')),
        if(selected=='body_weight')const Text('One weight entry per calendar week. Edit the existing entry if needed.'),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:(){if(form.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save'))],
    )));
    final parsed=double.tryParse(value.text.trim());final note=notes.text.trim();value.dispose();notes.dispose();
    if(ok!=true||parsed==null)return;
    try{await repo.saveMeasurement(id:row?['id'] as int?,key:selected,date:date,value:parsed,notes:note);_refresh();}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save: ${_error(e)}')));}
  }
  Future<void> _benchmark({Map<String,Object?>? row}) async {
    final form=GlobalKey<FormState>();final value=TextEditingController(text:row?['value']?.toString()??'');
    final notes=TextEditingController(text:row?['notes'] as String? ?? '');
    var key=row?['metric_key'] as String? ?? 'pushups_max';
    var date=row==null?DateTime.now():DateTime.parse(row['recorded_date'] as String);
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:Text(row==null?'Record benchmark retest':'Edit benchmark'),
      content:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(initialValue:key,decoration:const InputDecoration(labelText:'Benchmark'),
          items:[for(final e in labels.entries)DropdownMenuItem(value:e.key,child:Text(e.value))],onChanged:(v){if(v!=null)update(()=>key=v);}),
        TextFormField(controller:value,keyboardType:TextInputType.number,
          decoration:InputDecoration(labelText:key=='plank_seconds'?'Seconds':key=='combat_rounds'?'Rounds':'Repetitions'),
          validator:(v)=>FitnessProgressRepository.validateBenchmark(key,int.tryParse((v??'').trim()))),
        TextButton(onPressed:()async{final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2000),lastDate:DateTime.now());if(d!=null&&ctx.mounted)update(()=>date=d);},child:Text('Test date: ${FitnessProgressRepository.dateKey(date)}')),
        TextFormField(controller:notes,maxLines:2,decoration:const InputDecoration(labelText:'Notes (optional)')),
        const Text('Record a completed, controlled test. Use consistent technique when retesting.'),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:(){if(form.currentState!.validate())Navigator.pop(ctx,true);},child:const Text('Save retest'))],
    )));
    final parsed=int.tryParse(value.text.trim());final note=notes.text.trim();value.dispose();notes.dispose();
    if(ok!=true||parsed==null)return;
    try{await repo.saveBenchmark(id:row?['id'] as int?,key:key,date:date,value:parsed,notes:note);_refresh();}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save: ${_error(e)}')));}
  }
  Future<bool> _confirm(String type) async => await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
    title:Text('Delete $type?'),content:const Text('This removes the selected historical record.'),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))],
  ))??false;
  Widget _measurementRow(Map<String,Object?> r)=>ListTile(dense:true,
    title:Text('${r['measurement_key']=='body_weight'?'Body weight':'Waist'} · ${r['value']} ${r['unit']}'),
    subtitle:Text('${r['recorded_date']}${(r['notes'] as String? ?? '').isEmpty?'':' · ${r['notes']}'}'),
    trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='edit')_measurement(row:r);if(v=='delete'&&await _confirm('measurement')){await repo.deleteMeasurement(r['id'] as int);_refresh();}},
      itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]));
  Widget _benchmarkRow(Map<String,Object?> r)=>ListTile(dense:true,
    title:Text('${labels[r['metric_key']]} · ${r['value']} ${r['unit']}'),
    subtitle:Text('${r['recorded_date']} · ${r['source']=='user_baseline'?'User-provided baseline':'Retest'}${(r['notes'] as String? ?? '').isEmpty?'':' · ${r['notes']}'}'),
    trailing:r['source']=='user_baseline'?const Icon(Icons.verified_outlined,semanticLabel:'Baseline'):
      PopupMenuButton<String>(onSelected:(v)async{if(v=='edit')_benchmark(row:r);if(v=='delete'&&await _confirm('benchmark')){await repo.deleteBenchmark(r['id'] as int);_refresh();}},
        itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]));
  @override Widget build(BuildContext context){
    final week=FitnessProgressRepository.weekStart(DateTime.now());
    return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('Measurements & benchmarks',style:Theme.of(context).textTheme.titleMedium),
      const SizedBox(height:4),Text('Record actual measurements and dated performance tests. Programme targets are not results.',style:Theme.of(context).textTheme.bodySmall),
      Wrap(spacing:8,runSpacing:6,children:[
        OutlinedButton.icon(onPressed:()=>_measurement(),icon:const Icon(Icons.monitor_weight_outlined),label:const Text('Log weekly weight')),
        OutlinedButton.icon(onPressed:()=>_measurement(key:'waist'),icon:const Icon(Icons.straighten),label:const Text('Log waist')),
        FilledButton.tonalIcon(onPressed:()=>_benchmark(),icon:const Icon(Icons.flag_outlined),label:const Text('Record benchmark')),
      ]),
      const SizedBox(height:8),
      FutureBuilder<List<Map<String,Object?>>>(future:measurements,builder:(ctx,s){
        if(s.hasError)return const Text('Measurements could not be loaded.');
        if(!s.hasData)return const LinearProgressIndicator();
        final rows=s.data!;final weekly=rows.where((r)=>r['measurement_key']=='body_weight'&&r['week_start']==week).toList();
        return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(weekly.isEmpty?'No weight entered for this week yet.':'This week: ${weekly.first['value']} kg · ${weekly.first['recorded_date']}'),
          if(weekly.isNotEmpty)Align(alignment:Alignment.centerRight,child:TextButton(onPressed:()=>_measurement(row:weekly.first),child:const Text('Edit this week’s weight'))),
          const Divider(),
          if(rows.isEmpty)const Text('Measurement history appears here after your first entry.'),
          for(final r in rows.take(6))_measurementRow(r),
        ]);
      }),
      const Divider(),Text('Performance tests',style:Theme.of(context).textTheme.titleSmall),
      FutureBuilder<List<Map<String,Object?>>>(future:benchmarks,builder:(ctx,s){
        if(s.hasError)return const Text('Benchmarks could not be loaded.');
        if(!s.hasData)return const LinearProgressIndicator();
        if(s.data!.isEmpty)return const Text('No benchmarks recorded yet.');
        return Column(children:[for(final r in s.data!.take(8))_benchmarkRow(r)]);
      }),
    ])));
  }
}