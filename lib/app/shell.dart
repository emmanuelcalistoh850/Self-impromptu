import 'package:flutter/material.dart';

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
    body: selected == 0 ? const _Home() : Center(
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

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(12),
    children: [
      Text('Daily overview', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      for (final title in ['Study schedule', 'Active projects', 'Habit progress', 'Goals'])
        Card(child: ListTile(title: Text(title), subtitle: const Text('No records yet'))),
    ],
  );
}
