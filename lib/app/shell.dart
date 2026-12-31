import '../features/analytics/analytics_page.dart';
import '../features/reminders/reminder_settings_page.dart';
import '../features/backup/backup_restore_page.dart';
import '../features/goals/goals_page.dart';
import '../features/journal/journal_page.dart';
import 'package:flutter/material.dart';
import '../features/study/study_page.dart';
import '../features/library/library_page.dart';
import '../features/fitness/fitness_page.dart';
import '../features/habits/habits_page.dart';
import '../features/projects/projects_page.dart';
import '../core/database/dashboard_repository.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selected = 0;
  static const labels = ['Home', 'Study', 'Projects', 'Habits', 'More'];
  static const icons = [
    Icons.dashboard_outlined, Icons.school_outlined,
    Icons.folder_outlined, Icons.check_circle_outline, Icons.more_horiz,
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(selected == 0 ? 'Self Impromptu' : labels[selected])),
    body: selected == 0 ? const _Home() : selected == 1 ? const StudyPage() : selected == 2 ? const ProjectsPage() : selected == 3 ? const HabitsPage() : selected == 4 ? const _MorePage() : Center(
      child: Text('${labels[selected]} module — coming in a later phase'),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: selected,
      onDestinationSelected: (i) => setState(() => selected = i),
      destinations: [
        for (var i = 0; i < labels.length; i++)
          NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
      ],
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home();
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  late Future<Map<String, int>> counts;
  @override
  void initState() {
    super.initState();
    counts = DashboardRepository().counts();
  }

  void refresh() => setState(() => counts = DashboardRepository().counts());

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, int>>(
    future: counts,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Could not load local data.'),
          TextButton(onPressed: refresh, child: const Text('Retry')),
        ]));
      }
      final values = snapshot.data;
      return RefreshIndicator(
        onRefresh: () async { refresh(); await counts; },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            Text('Daily overview', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            for (final item in const {
              'Study schedule': 'study', 'Active projects': 'projects',
              'Habits': 'habits', 'Goals': 'goals',
            }.entries)
              Card(child: ListTile(title: Text(item.key),
                subtitle: Text(values == null ? 'Loading…' : '${values[item.value] ?? 0} records'))),
          ],
        ),
      );
    },
  );
}

class _MorePage extends StatelessWidget {
  const _MorePage();
  @override
  Widget build(BuildContext context) => ListView(padding:const EdgeInsets.all(12),children:[
    Card(child:ListTile(leading:const Icon(Icons.insights_outlined),title:const Text('Analytics & reports'),
      subtitle:const Text('Study, programming, fitness, sleep and progress'),
      trailing:const Icon(Icons.chevron_right),
      onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const AnalyticsPage())))),
    Card(child:ListTile(leading:const Icon(Icons.flag_outlined),title:const Text('Goals'),
      subtitle:const Text('Targets and milestones'),trailing:const Icon(Icons.chevron_right),
      onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const GoalsPage())))),
    Card(child:ListTile(leading:const Icon(Icons.edit_note),title:const Text('Journal'),
      subtitle:const Text('Reflections and achievements'),trailing:const Icon(Icons.chevron_right),
      onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const JournalPage())))),
    Card(child:ListTile(leading:const Icon(Icons.fitness_center),title:const Text('Fitness & recovery'),
      subtitle:const Text('Programme, workouts and sleep'),trailing:const Icon(Icons.chevron_right),
      onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const FitnessPage())))),
    Card(child:ListTile(leading:const Icon(Icons.local_library_outlined),title:const Text('Library'),
      subtitle:const Text('Books and reading progress'),trailing:const Icon(Icons.chevron_right),
      onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const LibraryPage())))),
    Card(child:ListTile(leading:const Icon(Icons.notifications_active_outlined),title:const Text('Reminders'),
      subtitle:const Text('Study sessions, habits and project deadlines'),trailing:const Icon(Icons.chevron_right),
      onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const ReminderSettingsPage())))),
    Card(child:ListTile(leading:const Icon(Icons.backup_outlined),title:const Text('Backup & restore'),
      subtitle:const Text('Protect or recover your offline data'),trailing:const Icon(Icons.chevron_right),
      onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const BackupRestorePage())))),
  ]);
}
