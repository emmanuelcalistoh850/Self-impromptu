import 'package:flutter/material.dart';

import '../../core/widgets/app_widgets.dart';
import 'project_repository.dart';
import '../../core/notifications/notification_service.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});
  @override
  State<ProjectsPage> createState()=>_ProjectsPageState();
}
class _ProjectsPageState extends State<ProjectsPage> {
  final repo=ProjectRepository();
  late Future<List<Map<String,Object?>>> rows;
  @override
  void initState(){super.initState();rows=repo.projects();}
  void refresh(){if(mounted)setState(()=>rows=repo.projects());}
  Future<void> add() async {
    final data=await entryDialog(context,'New project',withNotes:true);
    if(data==null)return;
    try{await repo.createProject(data['title']!,data['notes']??'');refresh();}catch(e){if(mounted)showError(context,e);}
  }
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String,Object?>>>(
      future: rows,
      builder: (ctx, snapshot) {
        if (snapshot.hasError) {
          return AppErrorState(
            message: 'Projects could not be loaded. Your saved tasks are unchanged.',
            onRetry: refresh,
          );
        }
        if (!snapshot.hasData) return const AppLoadingState();
        final data = snapshot.data!;
        final active = data.where((p) =>
            p['status'] != 'completed' && p['status'] != 'archived').length;
        final overdue = data.fold<int>(
          0, (sum, p) => sum + ((p['overdue'] as num?)?.toInt() ?? 0),
        );
        final tracked = data.fold<int>(
          0, (sum, p) => sum + ((p['tracked_minutes'] as num?)?.toInt() ?? 0),
        );
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            const AppPageHeader(
              eyebrow: 'PLAN & DELIVER',
              title: 'Project overview',
              subtitle: 'Break important work into tasks and track time spent.',
              icon: Icons.work_outline_rounded,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppMetricCard(
                    label: 'Active projects',
                    value: '$active',
                    icon: Icons.folder_open_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppMetricCard(
                    label: 'Overdue tasks',
                    value: '$overdue',
                    icon: Icons.warning_amber_rounded,
                    accent: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(3, 3, 3, 13),
              child: Text(
                'Total tracked time: ${tracked ~/ 60}h ${tracked % 60}m',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            AppSectionHeader(
              title: 'Your projects',
              subtitle: '${data.length} projects saved on this device',
              action: FilledButton.icon(
                onPressed: add,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New'),
              ),
            ),
            const SizedBox(height: 9),
            if (data.isEmpty)
              AppEmptyState(
                icon: Icons.work_outline_rounded,
                title: 'No projects yet',
                message: 'Create a project, add tasks and keep your progress in one place.',
                actionLabel: 'Create project',
                onAction: () => add(),
              ),
            for (final p in data)
              Builder(builder: (context) {
                final total = (p['total'] as num? ?? 0).toInt();
                final completed = (p['completed'] as num? ?? 0).toInt();
                final overdueCount = (p['overdue'] as num? ?? 0).toInt();
                final trackedMinutes = (p['tracked_minutes'] as num? ?? 0).toInt();
                final status = p['status'] as String? ?? 'active';
                final progress = total == 0 ? 0.0 : completed / total;
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ProjectDetail(project: p),
                      ));
                      refresh();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(p['title'] as String,
                                    style: Theme.of(context).textTheme.titleMedium),
                              ),
                              AppStatusChip(label: status, status: status),
                              const SizedBox(width: 5),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$completed of $total tasks complete',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              if (overdueCount > 0)
                                AppStatusChip(
                                  label: '$overdueCount overdue',
                                  status: 'overdue',
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(value: progress, minHeight: 7),
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Icon(Icons.timer_outlined, size: 16,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant),
                              const SizedBox(width: 5),
                              Text(
                                'Tracked: ${trackedMinutes ~/ 60}h ${trackedMinutes % 60}m',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

void showError(BuildContext context,Object e)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));

Future<Map<String,String>?> entryDialog(BuildContext context,String title,{bool withNotes=false,bool task=false,String initialNotes='',String initialTitle='',String initialPriority='medium',String? initialDue}) async {
  String name=initialTitle,notes=initialNotes,priority=initialPriority;
  DateTime? due=initialDue==null?null:DateTime.tryParse(initialDue);
  final key=GlobalKey<FormState>();
  return showDialog<Map<String,String>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set){
    return AlertDialog(title:Text(title),content:SingleChildScrollView(child:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextFormField(initialValue:initialTitle,decoration:const InputDecoration(labelText:'Title'),onChanged:(v)=>name=v,
        validator:(v)=>(v??'').trim().isEmpty?'Title required':null),
      if(withNotes)TextFormField(initialValue:initialNotes,decoration:const InputDecoration(labelText:'Notes'),onChanged:(v)=>notes=v),
      if(task)...[
        DropdownButtonFormField<String>(value:priority,decoration:const InputDecoration(labelText:'Priority'),
          items:[for(final v in ['low','medium','high'])DropdownMenuItem(value:v,child:Text(v))],onChanged:(v)=>set(()=>priority=v!)),
        TextButton(onPressed:()async{
          final d=await showDatePicker(context:ctx,initialDate:due??DateTime.now(),firstDate:DateTime(2000),lastDate:DateTime(2100));
          if(d!=null&&ctx.mounted)set(()=>due=d);
        },child:Text(due==null?'Set deadline':due!.toIso8601String().split('T').first)),
        if(due!=null)TextButton(onPressed:()=>set(()=>due=null),child:const Text('Clear deadline')),
      ],
    ]))),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
      FilledButton(onPressed:(){if(key.currentState!.validate())Navigator.pop(ctx,{'title':name.trim(),'notes':notes,'priority':priority,if(due!=null)'due':due!.toIso8601String().split('T').first});},child:const Text('Save')),
    ]);
  }));
}

class ProjectDetail extends StatefulWidget {
  final Map<String,Object?> project;
  const ProjectDetail({super.key,required this.project});
  @override
  State<ProjectDetail> createState()=>_ProjectDetailState();
}
class _ProjectDetailState extends State<ProjectDetail> {
  final repo=ProjectRepository();
  late Future<List<Map<String,Object?>>> tasks;
  late Future<List<Map<String,Object?>>> logs;
  int get id=>widget.project['id'] as int;
  @override
  void initState(){super.initState();reload();}
  void reload(){if(mounted)setState((){tasks=repo.tasks(id);logs=repo.logs(id);});}
  Future<void> syncDeadlineNotificationsSafely() async {
    try{await NotificationService.instance.syncDeadlineReminders();}
    catch(e){debugPrint('Project deadline reminders could not be refreshed: $e');}
  }
  Future<void> run(Future<void> Function() action)async{
    try{
      await action();
      reload();
      await syncDeadlineNotificationsSafely();
    }catch(e){if(mounted)showError(context,e);}
  }
  Future<void> addTask()async{
    final d=await entryDialog(context,'New task',task:true);
    if(d!=null)await run(()=>repo.addTask(id,d['title']!,d['priority']!,d['due']));
  }

  Future<void> startTimer() async {
    final available=await repo.tasks(id);
    if(!mounted)return;
    int? taskId;
    String language='';
    final description=TextEditingController();
    final languages=['','Python','Dart','Flutter','Java','JavaScript','TypeScript','C','C++','C#','MQL5','SQL','HTML/CSS','Other'];
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
      title:const Text('Start project timer'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<int?>(
          initialValue:taskId,
          decoration:const InputDecoration(labelText:'Task (optional)'),
          items:[
            const DropdownMenuItem<int?>(value:null,child:Text('General project work')),
            for(final task in available)DropdownMenuItem<int?>(
              value:(task['id'] as num).toInt(),
              child:Text(task['title'] as String,overflow:TextOverflow.ellipsis),
            ),
          ],
          onChanged:(v)=>set(()=>taskId=v),
        ),
        DropdownButtonFormField<String>(
          initialValue:language,
          decoration:const InputDecoration(labelText:'Programming language / tool'),
          items:[for(final value in languages)DropdownMenuItem(value:value,child:Text(value.isEmpty?'Not specified':value))],
          onChanged:(v)=>set(()=>language=v??''),
        ),
        TextField(
          controller:description,
          maxLength:500,
          maxLines:2,
          decoration:const InputDecoration(labelText:'Work description (optional)'),
        ),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Start timer')),
      ],
    )));
    final workDescription=description.text.trim();
    description.dispose();
    if(ok==true){
      await run(()=>repo.start(id,taskId:taskId,language:language,description:workDescription));
    }
  }
  Future<void> editProject()async{
    String status=widget.project['status'] as String,notes=widget.project['notes'] as String? ?? '';
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
      title:const Text('Project settings'),content:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:status,items:[for(final s in ['active','completed','archived'])DropdownMenuItem(value:s,child:Text(s))],onChanged:(v)=>set(()=>status=v!)),
        TextFormField(initialValue:notes,decoration:const InputDecoration(labelText:'Notes'),onChanged:(v)=>notes=v),
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))],
    )));
    if(ok==true)await run(() async {await repo.updateProject(id,status,notes);widget.project['status']=status;widget.project['notes']=notes;});
  }
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.project['title'] as String),
          actions: [
            IconButton(
              tooltip: 'Project settings',
              onPressed: editProject,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.view_kanban_outlined), text: 'Board'),
              Tab(icon: Icon(Icons.timer_outlined), text: 'Time'),
              Tab(icon: Icon(Icons.notes_outlined), text: 'Notes'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            FutureBuilder<List<Map<String,Object?>>>(
              future: tasks,
              builder: (ctx, snapshot) {
                if (snapshot.hasError) {
                  return AppErrorState(
                    message: 'Project tasks could not be loaded.',
                    onRetry: reload,
                  );
                }
                if (!snapshot.hasData) return const AppLoadingState();
                final taskRows = snapshot.data!;
                final done = taskRows.where((t) => t['status'] == 'done').length;
                final doing = taskRows.where((t) => t['status'] == 'doing').length;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    AppPageHeader(
                      eyebrow: 'PROJECT BOARD',
                      title: widget.project['title'] as String,
                      subtitle: 'Move each task forward and keep deadlines visible.',
                      icon: Icons.view_kanban_rounded,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: AppMetricCard(
                            label: 'Tasks complete',
                            value: '$done / ${taskRows.length}',
                            icon: Icons.task_alt_rounded,
                            accent: Theme.of(context).colorScheme.tertiary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppMetricCard(
                            label: 'In progress',
                            value: '$doing',
                            icon: Icons.pending_actions_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: addTask,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add task'),
                    ),
                    if (taskRows.isEmpty)
                      AppEmptyState(
                        icon: Icons.checklist_rounded,
                        title: 'No tasks in this project',
                        message: 'Add a first task, then move it through open, in progress and done.',
                        actionLabel: 'Add task',
                        onAction: () => addTask(),
                      ),
                    for (final status in ['open', 'doing', 'done']) ...[
                      const SizedBox(height: 16),
                      AppSectionHeader(
                        title: switch (status) {
                          'open' => 'To do',
                          'doing' => 'In progress',
                          _ => 'Completed',
                        },
                        subtitle: '${taskRows.where((t) => t['status'] == status).length} tasks',
                      ),
                      const SizedBox(height: 7),
                      for (final task in taskRows.where((t) => t['status'] == status))
                        Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () async {
                              await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => TaskDetail(task: task),
                              ));
                              reload();
                            },
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(task['title'] as String,
                                            style: Theme.of(context).textTheme.titleSmall),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${task['priority']} priority · ${task['due_at'] ?? 'No deadline'}',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  AppStatusChip(label: status, status: status),
                                  PopupMenuButton<String>(
                                    tooltip: 'Change task status',
                                    onSelected: (value) => run(
                                      () => repo.status(task['id'] as int, value),
                                    ),
                                    itemBuilder: (_) => [
                                      for (final value in ['open', 'doing', 'done'])
                                        PopupMenuItem(value: value, child: Text(value)),
                                    ],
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
            ),
            FutureBuilder<List<Map<String,Object?>>>(
              future: logs,
              builder: (ctx, snapshot) {
                if (snapshot.hasError) {
                  return AppErrorState(
                    message: 'Project time records could not be loaded.',
                    onRetry: reload,
                  );
                }
                if (!snapshot.hasData) return const AppLoadingState();
                final logRows = snapshot.data!;
                final active = logRows.any((r) => r['end_at'] == null);
                final totalMinutes = logRows.fold<int>(0, (sum, r) {
                  final startAt = DateTime.tryParse(r['start_at'] as String? ?? '');
                  final endAt = DateTime.tryParse(r['end_at'] as String? ?? '') ??
                      (r['end_at'] == null ? DateTime.now() : null);
                  return startAt == null || endAt == null || !endAt.isAfter(startAt)
                      ? sum
                      : sum + endAt.difference(startAt).inMinutes;
                });
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    AppPageHeader(
                      eyebrow: 'TIME TRACKING',
                      title: 'Project time',
                      subtitle: 'Measure effort spent on tasks and programming work.',
                      icon: Icons.timer_outlined,
                    ),
                    const SizedBox(height: 12),
                    AppMetricCard(
                      label: 'Total tracked time',
                      value: '${totalMinutes ~/ 60}h ${totalMinutes % 60}m',
                      icon: Icons.schedule_rounded,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: () => active ? run(() => repo.stop(id)) : startTimer(),
                      icon: Icon(active ? Icons.stop_rounded : Icons.play_arrow_rounded),
                      label: Text(active ? 'Stop active timer' : 'Start project timer'),
                    ),
                    const SizedBox(height: 14),
                    AppSectionHeader(
                      title: 'Time entries',
                      subtitle: '${logRows.length} recorded sessions',
                    ),
                    const SizedBox(height: 7),
                    if (logRows.isEmpty)
                      AppEmptyState(
                        icon: Icons.timer_outlined,
                        title: 'No time entries yet',
                        message: 'Start a project timer when you begin focused work.',
                        actionLabel: 'Start timer',
                        onAction: () => startTimer(),
                      ),
                    for (final entry in logRows)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry['end_at'] == null ? 'Timer running' : 'Completed session',
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                  ),
                                  AppStatusChip(
                                    label: entry['end_at'] == null ? 'Running' : 'Saved',
                                    status: entry['end_at'] == null ? 'active' : 'completed',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                [
                                  if ((entry['task_title'] as String? ?? '').isNotEmpty)
                                    entry['task_title'] as String,
                                  if ((entry['language'] as String? ?? '').isNotEmpty)
                                    entry['language'] as String,
                                  if ((entry['description'] as String? ?? '').isNotEmpty)
                                    entry['description'] as String,
                                  '${entry['start_at']} → ${entry['end_at'] ?? 'now'}',
                                ].join(' · '),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const AppPageHeader(
                  eyebrow: 'PROJECT REFERENCE',
                  title: 'Project notes',
                  subtitle: 'Keep important context close to the work.',
                  icon: Icons.notes_rounded,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      (widget.project['notes'] as String? ?? '').trim().isEmpty
                          ? 'No project notes have been added yet. Open project settings to add context.'
                          : widget.project['notes'] as String,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TaskDetail extends StatefulWidget {
  final Map<String,Object?> task;
  const TaskDetail({super.key,required this.task});
  @override
  State<TaskDetail> createState()=>_TaskDetailState();
}
class _TaskDetailState extends State<TaskDetail>{
  final repo=ProjectRepository();
  int get id=>widget.task['id'] as int;
  late Future<List<Map<String,Object?>>> rows;
  @override
  void initState(){super.initState();rows=repo.subtasks(id);}
  void reload(){if(mounted)setState(()=>rows=repo.subtasks(id));}
  Future<void> change(Future<void> Function() f)async{
    try{await f();reload();}catch(e){if(mounted)showError(context,e);}
  }
  Future<void> add()async{
    final d=await entryDialog(context,'New subtask');
    if(d!=null)await change(()=>repo.addSubtask(id,d['title']!));
  }
  Future<void> editTask()async{
    final d=await entryDialog(context,'Edit task',task:true,
      initialTitle:widget.task['title'] as String,
      initialPriority:widget.task['priority'] as String? ?? 'medium',
      initialDue:widget.task['due_at'] as String?);
    if(d==null)return;
    try{
      await repo.updateTask(id,d['title']!,d['priority']!,d['due']);
      widget.task['title']=d['title'];
      widget.task['priority']=d['priority'];
      widget.task['due_at']=d['due'];
      if(mounted)setState((){});
      try{await NotificationService.instance.syncDeadlineReminders();}
      catch(e){debugPrint('Project deadline reminders could not be refreshed: $e');}
    }catch(e){if(mounted)showError(context,e);}
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task['title'] as String),
        actions: [
          IconButton(
            tooltip: 'Edit task',
            onPressed: editTask,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String,Object?>>>(
        future: rows,
        builder: (ctx, snapshot) {
          if (snapshot.hasError) {
            return AppErrorState(
              message: 'Subtasks could not be loaded.',
              onRetry: reload,
            );
          }
          if (!snapshot.hasData) return const AppLoadingState();
          final subtaskRows = snapshot.data!;
          final done = subtaskRows.where((r) => r['done'] == 1).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              AppPageHeader(
                eyebrow: 'TASK DETAILS',
                title: widget.task['title'] as String,
                subtitle: 'Break this task into smaller, checkable steps.',
                icon: Icons.checklist_rounded,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppMetricCard(
                      label: 'Subtasks complete',
                      value: '$done / ${subtaskRows.length}',
                      icon: Icons.task_alt_rounded,
                      accent: Theme.of(context).colorScheme.tertiary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppMetricCard(
                      label: 'Remaining',
                      value: '${subtaskRows.length - done}',
                      icon: Icons.pending_actions_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppSectionHeader(
                title: 'Subtasks',
                subtitle: 'Tick each step when it is complete',
                action: FilledButton.icon(
                  onPressed: add,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ),
              const SizedBox(height: 8),
              if (subtaskRows.isEmpty)
                AppEmptyState(
                  icon: Icons.playlist_add_check_rounded,
                  title: 'No subtasks added',
                  message: 'Add the next small action needed to finish this task.',
                  actionLabel: 'Add subtask',
                  onAction: () => add(),
                ),
              for (final item in subtaskRows)
                Card(
                  child: CheckboxListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    title: Text(item['title'] as String),
                    value: item['done'] == 1,
                    onChanged: (v) => change(
                      () => repo.subtaskDone(item['id'] as int, v ?? false),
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
