import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/analytics/analytics_repository.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  final repository = AnalyticsRepository();
  int periodDays = 7;
  DateTime? customStart;
  DateTime? customEnd;
  late Future<AnalyticsReport> report;

  @override
  void initState() {
    super.initState();
    report = repository.load(days: periodDays);
  }

  void reload() {
    setState(() {
      report=customStart!=null&&customEnd!=null
        ?repository.load(startDate:customStart,endDate:customEnd)
        :repository.load(days:periodDays);
    });
  }

  void changePeriod(int value) {
    if (value == periodDays && customStart==null) return;
    setState(() {
      periodDays = value;
      customStart=null;
      customEnd=null;
      report = repository.load(days: value);
    });
  }

  Future<void> chooseCustomRange() async {
    final now=DateTime.now();
    final today=DateTime(now.year,now.month,now.day);
    final initial=DateTimeRange(
      start:customStart??today.subtract(const Duration(days:6)),
      end:customEnd??today,
    );
    final range=await showDateRangePicker(
      context:context,
      firstDate:DateTime(2000),
      lastDate:DateTime(today.year,today.month,today.day),
      initialDateRange:initial,
      helpText:'Choose analytics date range',
    );
    if(range==null)return;
    final count=DateTime(range.end.year,range.end.month,range.end.day)
      .difference(DateTime(range.start.year,range.start.month,range.start.day)).inDays+1;
    if(count>366){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content:Text('Choose a range of 366 days or less.')),
      );
      return;
    }
    setState(() {
      customStart=DateTime(range.start.year,range.start.month,range.start.day);
      customEnd=DateTime(range.end.year,range.end.month,range.end.day);
      periodDays=count;
      report=repository.load(startDate:customStart,endDate:customEnd);
    });
  }

  String duration(int minutes) {
    if (minutes <= 0) return '0 min';
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    return hours == 0 ? '$remainder min' : '${hours}h ${remainder}m';
  }

  String csvCell(Object? value) {
    final text=(value??'').toString();
    return '"${text.replaceAll('"','""')}"';
  }

  Future<void> exportCsv(AnalyticsReport data) async {
    final rows=<List<Object?>>[
      ['record_type','date','metric','value','unit','detail'],
      ['summary','','period_start',data.daily.first.date.toIso8601String().substring(0,10),'date','Inclusive'],
      ['summary','','period_end',data.daily.last.date.toIso8601String().substring(0,10),'date','Inclusive'],
      ['summary','','study_minutes',data.studyMinutes,'minutes','Recorded actual minutes, with planned-duration fallback'],
      ['summary','','programming_minutes',data.codingMinutes,'minutes','Stopped project timers'],
      ['summary','','workout_minutes',data.workoutMinutes,'minutes','Logged workout duration'],
      ['summary','','average_sleep_minutes',data.averageSleepMinutes,'minutes','Average per valid recorded sleep entry'],
      ['summary','','habit_completion_rate',data.habitCompletionRate,'ratio','Saved check-ins only'],
      ['summary','','average_mood',data.averageMood,'out_of_5','Entries with at least one rating in selected period'],
      ['summary','','average_productivity',data.averageProductivity,'out_of_5','Rated journal entries in selected period'],
      ['summary','','rated_journal_entries',data.ratedJournalEntries,'entries','Entries with at least one rating'],
      ['summary','','pages_read',data.pagesRead,'pages','All-time current reading positions for books with page counts'],
      ['summary','','pages_tracked',data.totalPagesTracked,'pages','All-time total pages across books with page counts'],
      ['summary','','workout_sets',data.workoutSets,'sets','Logged sets in selected period'],
      ['summary','','workout_reps',data.workoutReps,'reps','Recorded repetitions multiplied by sets when available'],
      ['summary','','workout_rounds',data.workoutRounds,'rounds','Logged rounds in selected period'],
      ['summary','','average_workout_intensity',data.averageWorkoutIntensity,'out_of_10','Rated workouts in selected period'],
      for(final entry in data.codingMinutesByProject.entries)
        ['coding_project','','minutes',entry.value,'minutes',entry.key],
      for(final entry in data.codingMinutesByTask.entries)
        ['coding_task','','minutes',entry.value,'minutes',entry.key],
      for(final entry in data.codingMinutesByLanguage.entries)
        ['coding_language','','minutes',entry.value,'minutes',entry.key],
      for(final entry in data.pagesReadBySubject.entries)
        ['reading_subject','','pages_read',entry.value,'pages',entry.key],
      ['summary','','goal_completion_rate',data.goalCompletionRate,'ratio','All-time'],
      ['summary','','milestone_completion_rate',data.milestoneCompletionRate,'ratio','All-time'],
      ['summary','','task_completion_rate',data.taskCompletionRate,'ratio','All-time'],
      for(final day in data.daily)...[
        ['daily',day.date.toIso8601String().substring(0,10),'study_minutes',day.studyMinutes,'minutes',''],
        ['daily',day.date.toIso8601String().substring(0,10),'programming_minutes',day.codingMinutes,'minutes',''],
        ['daily',day.date.toIso8601String().substring(0,10),'workout_minutes',day.workoutMinutes,'minutes',''],
        ['daily',day.date.toIso8601String().substring(0,10),'sleep_minutes',day.sleepMinutes,'minutes',''],
        ['daily',day.date.toIso8601String().substring(0,10),'habit_checks',day.habitChecks,'checks',''],
        ['daily',day.date.toIso8601String().substring(0,10),'habits_completed',day.habitsCompleted,'checks',''],
      ],
    ];
    final content=rows.map((row)=>row.map(csvCell).join(',')).join('\r\n');
    try{
      final result=await SharePlus.instance.share(ShareParams(
        title:'Self Impromptu analytics',
        subject:'Self Impromptu analytics report',
        files:[XFile.fromData(utf8.encode(content),mimeType:'text/csv')],
        fileNameOverrides:['self-impromptu-analytics-${DateTime.now().toIso8601String().substring(0,10)}.csv'],
      ));
      if(!mounted)return;
      if(result.status==ShareResultStatus.unavailable){
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No compatible app is available to share the CSV.')));
      }
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('CSV export failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Analytics')),
    body: FutureBuilder<AnalyticsReport>(
    future: report,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.analytics_outlined, size: 42),
            const SizedBox(height: 12),
            const Text('Analytics could not be loaded.'),
            const SizedBox(height: 8),
            TextButton.icon(onPressed: reload,
              icon: const Icon(Icons.refresh), label: const Text('Try again')),
          ]),
        ));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final data = snapshot.data!;
      return RefreshIndicator(
        onRefresh: () async {
          reload();
          await report;
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Your activity at a glance',
              style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text('Records from the selected period, calculated from this device.'),
            const SizedBox(height: 8),
            Align(alignment:Alignment.centerLeft,child:OutlinedButton.icon(
              onPressed:()=>exportCsv(data),
              icon:const Icon(Icons.download_outlined),
              label:const Text('Export CSV report'),
            )),
            const SizedBox(height: 16),
            Wrap(spacing: 8,runSpacing:6,children: [
              ChoiceChip(label: const Text('7 days'), selected: customStart==null&&periodDays == 7,
                onSelected: (_) => changePeriod(7)),
              ChoiceChip(label: const Text('30 days'), selected: customStart==null&&periodDays == 30,
                onSelected: (_) => changePeriod(30)),
              ChoiceChip(label: const Text('90 days'), selected: customStart==null&&periodDays == 90,
                onSelected: (_) => changePeriod(90)),
              ChoiceChip(label: const Text('1 year'), selected: customStart==null&&periodDays == 365,
                onSelected: (_) => changePeriod(365)),
              ActionChip(
                avatar:const Icon(Icons.date_range_outlined,size:18),
                label:Text(customStart==null?'Custom range':'Change range'),
                onPressed:chooseCustomRange,
              ),
            ]),
            if(customStart!=null&&customEnd!=null)
              Padding(
                padding:const EdgeInsets.only(top:8),
                child:Text(
                  '${customStart!.toIso8601String().substring(0,10)} to ${customEnd!.toIso8601String().substring(0,10)}',
                  style:Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 8),
            _ActivityChart(days: data.daily),
            const SizedBox(height: 8),
            Text(customStart==null
              ?'Activity totals · last $periodDays days'
              :'Activity totals · selected date range',
              style:Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                _MetricCard(title: 'Study time',
                  value: duration(data.studyMinutes),
                  subtitle: 'Actual minutes where recorded; planned duration otherwise',
                  icon: Icons.school_outlined),
                _MetricCard(title: 'Programming',
                  value: duration(data.codingMinutes),
                  subtitle: 'Stopped project timers',
                  icon: Icons.code),
                _MetricCard(title: 'Exercise',
                  value: duration(data.workoutMinutes),
                  subtitle: 'Logged workout duration',
                  icon: Icons.fitness_center),
                _MetricCard(title: 'Average sleep',
                  value: data.averageSleepMinutes == 0
                    ? '—' : duration(data.averageSleepMinutes),
                  subtitle: 'Average per recorded night',
                  icon: Icons.bedtime_outlined),
              ],
            ),
            const SizedBox(height: 12),
            _BreakdownCard(title: 'Study time by subject',
              values: data.studyMinutesBySubject,
              color: Theme.of(context).colorScheme.primary,
              formatDuration: duration),
            _BreakdownCard(title: 'Programming time by project',
              values: data.codingMinutesByProject,
              color: Theme.of(context).colorScheme.secondary,
              formatDuration: duration),
            _BreakdownCard(title:'Programming time by task',
              values:data.codingMinutesByTask,
              color:Theme.of(context).colorScheme.secondary,
              formatDuration:duration),
            _BreakdownCard(title:'Programming time by language',
              values:data.codingMinutesByLanguage,
              color:Theme.of(context).colorScheme.secondary,
              formatDuration:duration),
            _BreakdownCard(title: 'Exercise time by activity',
              values: data.workoutMinutesByActivity,
              color: Theme.of(context).colorScheme.tertiary,
              formatDuration: duration),
            const SizedBox(height: 8),
            Card(child:Padding(
              padding:const EdgeInsets.all(14),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text('Training volume',style:Theme.of(context).textTheme.titleMedium),
                const SizedBox(height:8),
                Row(children:[
                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Text('Sets'),
                    Text('${data.workoutSets}',style:Theme.of(context).textTheme.headlineSmall),
                  ])),
                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Text('Repetitions'),
                    Text('${data.workoutReps}',style:Theme.of(context).textTheme.headlineSmall),
                  ])),
                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Text('Rounds'),
                    Text('${data.workoutRounds}',style:Theme.of(context).textTheme.headlineSmall),
                  ])),
                ]),
                Text(data.ratedWorkoutEntries==0?'No intensity ratings in this period.':'Average intensity: ${data.averageWorkoutIntensity.toStringAsFixed(1)} / 10 · ${data.ratedWorkoutEntries} rated sessions'),
              ]),
            )),
            _BreakdownCard(
              title:'Pages read by subject · all-time',
              values:data.pagesReadBySubject,
              color:Theme.of(context).colorScheme.primary,
              formatDuration:(pages)=>'$pages pages',
            ),
            Card(child:ListTile(
              leading:const Icon(Icons.menu_book_outlined),
              title:Text('${data.pagesRead} / ${data.totalPagesTracked} pages tracked'),
              subtitle:const Text('Sum of current page positions for books with page counts.'),
            )),
            const SizedBox(height: 12),
            Card(child:Padding(
              padding:const EdgeInsets.all(14),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text('Mood & productivity',style:Theme.of(context).textTheme.titleMedium),
                const SizedBox(height:8),
                Row(children:[
                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Text('Average mood'),
                    Text(data.averageMood==0?'—':'${data.averageMood.toStringAsFixed(1)} / 5',style:Theme.of(context).textTheme.headlineSmall),
                  ])),
                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Text('Average productivity'),
                    Text(data.averageProductivity==0?'—':'${data.averageProductivity.toStringAsFixed(1)} / 5',style:Theme.of(context).textTheme.headlineSmall),
                  ])),
                ]),
                Text('${data.ratedJournalEntries} journal entries with at least one rating',style:Theme.of(context).textTheme.bodySmall),
              ]),
            )),
            const SizedBox(height: 20),
            Text('Consistency and progress',
              style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            _ProgressCard(
              title: 'Habit check-ins',
              value: data.habitCompletionRate,
              detail: '${data.habitsCompleted} completed of ${data.habitChecks} recorded check-ins',
              emptyText: 'No habit check-ins recorded in this period.',
            ),
            _ProgressCard(
              title: 'Reading progress',
              value: data.averageBookProgress,
              detail: '${data.completedBooks} completed of ${data.totalBooks} books · average progress · all-time',
              emptyText: 'Import books and update reading progress to see this metric.',
              hasData: data.totalBooks > 0,
            ),
            _ProgressCard(
              title: 'Goal completion',
              value: data.goalCompletionRate,
              detail: '${data.completedGoals} completed of ${data.totalGoals} goals · all-time',
              emptyText: 'Create goals to start measuring completion.',
              hasData: data.totalGoals > 0,
            ),
            _ProgressCard(
              title: 'Goal milestones',
              value: data.milestoneCompletionRate,
              detail: '${data.completedMilestones} completed of ${data.totalMilestones} milestones · all-time',
              emptyText: 'Add milestones to your goals to track progress.',
              hasData: data.totalMilestones > 0,
            ),
            _ProgressCard(
              title: 'Task completion',
              value: data.taskCompletionRate,
              detail: '${data.completedTasks} completed of ${data.totalTasks} tasks · all-time',
              emptyText: 'Create project tasks to see completion progress.',
              hasData: data.totalTasks > 0,
            ),
            const SizedBox(height: 16),
            Text('Long-term overview',
              style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(child: Column(children: [
              _SummaryRow(label: 'Goals completed',
                value: '${data.completedGoals} / ${data.totalGoals}'),
              const Divider(height: 1),
              _SummaryRow(label: 'Active projects',
                value: '${data.activeProjects}'),
              const Divider(height: 1),
              _SummaryRow(label: 'Completed projects',
                value: '${data.completedProjects}'),
              const Divider(height: 1),
              _SummaryRow(label: 'Books in library',
                value: '${data.totalBooks}'),
              const Divider(height: 1),
              _SummaryRow(label: 'Journal entries · selected period',
                value: '${data.journalEntries}'),
            ])),
            const SizedBox(height: 12),
            Text(
              'Metric notes: habit percentage uses saved check-ins only; days without a check-in are not treated as failures. Sleep average uses valid recorded sleep entries ending within the selected period. Goals, milestones, books and project totals are all-time figures. Study time uses the actual minutes recorded at completion; older sessions without an actual duration fall back to the scheduled duration. Coding time includes stopped timers only; a currently running timer is excluded.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
    },
  ));
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Icon(icon, size: 18, color: colors.primary),
            const SizedBox(width: 6),
            Expanded(child: Text(title, maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge)),
          ]),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold)),
          Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    ));
  }
}

class _ProgressCard extends StatelessWidget {
  final String title;
  final double value;
  final String detail;
  final String emptyText;
  final bool hasData;

  const _ProgressCard({
    required this.title,
    required this.value,
    required this.detail,
    required this.emptyText,
    this.hasData = true,
  });

  @override
  Widget build(BuildContext context) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(title,
          style: Theme.of(context).textTheme.titleMedium)),
        Text(hasData ? '${(value * 100).round()}%' : '—',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold)),
      ]),
      const SizedBox(height: 10),
      LinearProgressIndicator(value: hasData ? value.clamp(0.0, 1.0).toDouble() : 0),
      const SizedBox(height: 8),
      Text(hasData ? detail : emptyText,
        style: Theme.of(context).textTheme.bodySmall),
    ]),
  ));
}

class _BreakdownCard extends StatelessWidget {
  final String title;
  final Map<String, int> values;
  final Color color;
  final String Function(int) formatDuration;

  const _BreakdownCard({
    required this.title,
    required this.values,
    required this.color,
    required this.formatDuration,
  });

  @override
  Widget build(BuildContext context) {
    final rows = values.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = rows.isEmpty ? 0 : rows.first.value;
    return Card(child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          Text('No records in this period.',
            style: Theme.of(context).textTheme.bodySmall),
        for (final row in rows) Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(row.key,
                maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text(formatDuration(row.value),
                style: Theme.of(context).textTheme.labelLarge),
            ]),
            const SizedBox(height: 5),
            LinearProgressIndicator(
              value: maxValue == 0 ? 0 : row.value / maxValue,
              color: color,
            ),
          ]),
        ),
      ]),
    ));
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(children: [
      Expanded(child: Text(label)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    ]),
  );
}

class _ActivityChart extends StatelessWidget {
  final List<DailyAnalytics> days;
  const _ActivityChart({required this.days});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final maxValue = days.fold<int>(0, (max, day) {
      final value = [day.studyMinutes, day.codingMinutes, day.workoutMinutes, day.sleepMinutes]
          .fold<int>(0, (a, b) => a > b ? a : b);
      return value > max ? value : max;
    });
    final scale = maxValue == 0 ? 1 : maxValue;
    const weekday = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    Widget legend(Color color, String label) => Row(mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 9, height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]);

    return Card(child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Daily activity',
          style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text('Recorded minutes by activity · study uses actual minutes where recorded',
          style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, constraints) {
          final chartWidth = days.length <= 7
              ? constraints.maxWidth
              : days.length * 24.0;
          final slotWidth = chartWidth / days.length;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [for (final day in days)
                  SizedBox(width: slotWidth, child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _bar(day.studyMinutes, scale, colors.primary),
                          const SizedBox(width: 1),
                          _bar(day.codingMinutes, scale, colors.secondary),
                          const SizedBox(width: 1),
                          _bar(day.workoutMinutes, scale, colors.tertiary),
                        const SizedBox(width: 1),
                        _bar(day.sleepMinutes, scale, colors.onSurfaceVariant),
                        ],
                      )),
                      const SizedBox(height: 7),
                      Text(days.length > 7 ? '${day.date.day}' : weekday[day.date.weekday - 1],
                        style: Theme.of(context).textTheme.labelSmall),
                    ],
                  )),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 6, children: [
          legend(colors.primary, 'Study'),
          legend(colors.secondary, 'Programming'),
          legend(colors.tertiary, 'Exercise'),
          legend(colors.onSurfaceVariant, 'Sleep'),
        ]),
      ]),
    ));
  }

  Widget _bar(int value, int maxValue, Color color) => Container(
    width: 4,
    height: value == 0 ? 2 : (value / maxValue * 112).clamp(2.0, 112.0).toDouble(),
    decoration: BoxDecoration(
      color: color,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
    ),
  );
}
