import 'package:flutter/material.dart';

import '../core/database/dashboard_repository.dart';
import '../core/theme/app_theme.dart';
import '../features/account/account_page.dart';
import '../core/update/update_service.dart';
import '../features/analytics/analytics_page.dart';
import '../features/backup/backup_restore_page.dart';
import '../features/fitness/fitness_page.dart';
import '../features/goals/goals_page.dart';
import '../features/habits/habits_page.dart';
import '../features/journal/journal_page.dart';
import '../features/library/library_page.dart';
import '../features/projects/projects_page.dart';
import '../features/reminders/reminder_settings_page.dart';
import '../features/study/study_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selected = 0;
  late final List<Widget?> pages;

  @override
  void initState() {
    super.initState();
    pages = List<Widget?>.filled(5, null);
    pages[0] = _Home(onNavigate: select);
    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)UpdateService.check(context);});
  }

  void select(int index) {
    setState(() {
      selected = index;
      // Reload the planner when returning from the library.
      if (index == 1) pages[index] = null;
      pages[index] ??= switch (index) {
        1 => const StudyPage(),
        2 => const ProjectsPage(),
        3 => const HabitsPage(),
        4 => const _MorePage(),
        _ => _Home(onNavigate: select),
      };
    });
  }

  static const labels = ['Home', 'Study', 'Projects', 'Habits', 'More'];
  static const icons = [
    Icons.grid_view_rounded,
    Icons.menu_book_rounded,
    Icons.work_outline_rounded,
    Icons.check_circle_outline_rounded,
    Icons.apps_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final title = selected == 0 ? 'Self Impromptu' : labels[selected];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Center(
                child: Icon(Icons.bolt_rounded, color: Colors.white, size: 19),
              ),
            ),
            const SizedBox(width: 10),
            Text(title),
          ],
        ),
        actions: [
          if (selected == 0)
            IconButton(tooltip: 'Account', icon: const Icon(Icons.account_circle_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountPage()))),
          if (selected == 0)
            IconButton(tooltip: 'Check for updates', onPressed: () => UpdateService.check(context, manual: true), icon: const Icon(Icons.system_update_alt)),
          if (selected == 0)
            IconButton(
              tooltip: 'More modules',
              onPressed: () => select(4),
              icon: const Icon(Icons.apps_rounded),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(
        index: selected,
        children: [for (var i = 0; i < pages.length; i++) pages[i] ?? const SizedBox.shrink()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: select,
        destinations: [
          for (var i = 0; i < labels.length; i++)
            NavigationDestination(
              icon: Icon(icons[i]),
              selectedIcon: Icon(icons[i]),
              label: labels[i],
            ),
        ],
      ),
    );
  }
}

class _Home extends StatefulWidget {
  const _Home({required this.onNavigate});
  final ValueChanged<int> onNavigate;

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

  Future<void> refresh() async {
    final next = DashboardRepository().counts();
    setState(() => counts = next);
    await next;
  }

  void openBarePage(String title, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: page,
      ),
    ));
  }

  void openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get todayLabel {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final now = DateTime.now();
    return '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FutureBuilder<Map<String, int>>(
      future: counts,
      builder: (context, snapshot) {
        final values = snapshot.data ?? const <String, int>{};
        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.navy, Color(0xFF1B4078)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -24,
                      top: -24,
                      child: Icon(Icons.bolt_rounded, size: 132, color: Colors.white.withValues(alpha: 0.07)),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(todayLabel.toUpperCase(), style: text.labelMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.72),
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        )),
                        const SizedBox(height: 10),
                        Text(greeting, style: text.headlineMedium?.copyWith(color: Colors.white)),
                        const SizedBox(height: 6),
                        Text('Make today count. One focused step at a time.',
                          style: text.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.86))),
                        const SizedBox(height: 18),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.navy,
                            minimumSize: const Size(0, 44),
                          ),
                          onPressed: () => widget.onNavigate(1),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.play_arrow_rounded, size: 19),
                            SizedBox(width: 6),
                            Text('Open study planner'),
                          ]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionHeading(title: 'Your workspace', subtitle: 'A quick look at what is active'),
              const SizedBox(height: 12),
              if (snapshot.hasError)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      const Icon(Icons.cloud_off_outlined, color: AppTheme.red),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('Could not load your local summary. Your saved records have not been changed.')),
                      IconButton(onPressed: refresh, icon: const Icon(Icons.refresh_rounded), tooltip: 'Retry'),
                    ]),
                  ),
                )
              else
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.4,
                  children: [
                    _StatCard(label: 'Planned sessions', value: values['study'], icon: Icons.menu_book_rounded, tint: const Color(0xFFEAF0FB)),
                    _StatCard(label: 'Active projects', value: values['projects'], icon: Icons.work_outline_rounded, tint: const Color(0xFFFFECEE)),
                    _StatCard(label: 'Active habits', value: values['habits'], icon: Icons.check_circle_outline_rounded, tint: const Color(0xFFE8F5F1)),
                    _StatCard(label: 'Active goals', value: values['goals'], icon: Icons.flag_outlined, tint: const Color(0xFFFFF4E5)),
                  ],
                ),
              const SizedBox(height: 24),
              const _SectionHeading(title: 'Quick access', subtitle: 'Go straight to the work you need to do'),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.05,
                children: [
                  _QuickAction(icon: Icons.menu_book_rounded, label: 'Study planner', onTap: () => widget.onNavigate(1)),
                  _QuickAction(icon: Icons.work_outline_rounded, label: 'Projects', onTap: () => widget.onNavigate(2)),
                  _QuickAction(icon: Icons.fitness_center_rounded, label: 'Fitness', onTap: () => openBarePage('Fitness & recovery', const FitnessPage())),
                  _QuickAction(icon: Icons.local_library_outlined, label: 'My library', onTap: () => openBarePage('Reading library', const LibraryPage())),
                  _QuickAction(icon: Icons.check_circle_outline_rounded, label: 'Habits', onTap: () => widget.onNavigate(3)),
                  _QuickAction(icon: Icons.insights_rounded, label: 'Analytics', onTap: () => openPage(const AnalyticsPage())),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => openPage(const BackupRestorePage()),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(color: const Color(0xFFEAF0FB), borderRadius: BorderRadius.circular(13)),
                        child: const Icon(Icons.shield_outlined, color: AppTheme.navy),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Protect your progress', style: TextStyle(fontWeight: FontWeight.w700)),
                        SizedBox(height: 3),
                        Text('Create or restore an offline backup', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                      ])),
                      const Icon(Icons.chevron_right_rounded),
                    ]),
                  ),
                ),
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 3),
      Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.tint});
  final String label;
  final int? value;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(children: [
          Container(
            width: 31, height: 31,
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppTheme.navy, size: 18),
          ),
          const Spacer(),
          if (value == null) const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value?.toString() ?? '—', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppTheme.navy)),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
        ]),
      ]),
    ),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(children: [
          Icon(icon, color: AppTheme.navy, size: 20),
          const SizedBox(width: 9),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppTheme.muted),
        ]),
      ),
    ),
  );
}

class _MorePage extends StatelessWidget {
  const _MorePage();

  void open(BuildContext context, String title, Widget page, {bool wrap = false}) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => wrap
      ? Scaffold(appBar: AppBar(title: Text(title)), body: page)
      : page));
  }

  @override
  Widget build(BuildContext context) {
    final modules = <({String title, String description, IconData icon, Color tint, Widget page})>[
      (title: 'Fitness & recovery', description: 'Training plan, workouts and sleep', icon: Icons.fitness_center_rounded, tint: const Color(0xFFE8F5F1), page: const FitnessPage()),
      (title: 'Reading library', description: 'Books, files and reading progress', icon: Icons.local_library_outlined, tint: const Color(0xFFEAF0FB), page: const LibraryPage()),
      (title: 'Goals & milestones', description: 'Long-term targets and progress', icon: Icons.flag_outlined, tint: const Color(0xFFFFF4E5), page: const GoalsPage()),
      (title: 'Journal', description: 'Reflections and daily reviews', icon: Icons.edit_note_rounded, tint: const Color(0xFFF2ECFA), page: const JournalPage()),
      (title: 'Analytics & reports', description: 'Activity trends and performance', icon: Icons.insights_rounded, tint: const Color(0xFFFFECEE), page: const AnalyticsPage()),
      (title: 'Reminders', description: 'Study, habit and project alerts', icon: Icons.notifications_active_outlined, tint: const Color(0xFFEAF0FB), page: const ReminderSettingsPage()),
      (title: 'Backup & restore', description: 'Protect or recover offline data', icon: Icons.backup_outlined, tint: const Color(0xFFE8F5F1), page: const BackupRestorePage()),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Everything in one place', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
            SizedBox(height: 5),
            Text('Choose a workspace to continue.', style: TextStyle(color: Color(0xFFD7E1F2), fontSize: 13)),
          ]),
        ),
        const SizedBox(height: 20),
        for (final module in modules)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => open(context, module.title, module.page,
                  wrap: module.page is FitnessPage || module.page is LibraryPage),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(color: module.tint, borderRadius: BorderRadius.circular(14)),
                      child: Icon(module.icon, color: AppTheme.navy, size: 23),
                    ),
                    const SizedBox(width: 13),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(module.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      const SizedBox(height: 3),
                      Text(module.description, style: Theme.of(context).textTheme.bodySmall),
                    ])),
                    const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
                  ]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
