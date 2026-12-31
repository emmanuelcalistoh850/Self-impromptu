import '../database/app_database.dart';

String _dateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

int calculateStudyDurationMinutes(int scheduledMinutes, int? actualMinutes) =>
    actualMinutes ?? scheduledMinutes;

int inclusiveAnalyticsDays(DateTime start,DateTime end) {
  final first=DateTime(start.year,start.month,start.day);
  final last=DateTime(end.year,end.month,end.day);
  if(last.isBefore(first))throw ArgumentError('Start date must not be after end date.');
  return last.difference(first).inDays+1;
}

DateTime? _parseDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}

class DailyAnalytics {
  final DateTime date;
  int studyMinutes = 0;
  int codingMinutes = 0;
  int workoutMinutes = 0;
  int sleepMinutes = 0;
  int habitChecks = 0;
  int habitsCompleted = 0;

  DailyAnalytics(this.date);
}

class AnalyticsReport {
  final int periodDays;
  final List<DailyAnalytics> daily;
  final int studyMinutes;
  final int codingMinutes;
  final int workoutMinutes;
  final int averageSleepMinutes;
  final double habitCompletionRate;
  final int habitChecks;
  final int habitsCompleted;
  final int totalGoals;
  final int completedGoals;
  final int totalMilestones;
  final int completedMilestones;
  final int totalBooks;
  final int completedBooks;
  final double averageBookProgress;
  final int activeProjects;
  final int completedProjects;
  final int totalTasks;
  final int completedTasks;
  final int journalEntries;
  final double averageMood;
  final double averageProductivity;
  final int ratedJournalEntries;
  final int pagesRead;
  final int totalPagesTracked;
  final Map<String,int> pagesReadBySubject;
  final int workoutSets;
  final int workoutReps;
  final int workoutRounds;
  final double averageWorkoutIntensity;
  final int ratedWorkoutEntries;
  final Map<String, int> studyMinutesBySubject;
  final Map<String, int> codingMinutesByProject;
  final Map<String,int> codingMinutesByTask;
  final Map<String,int> codingMinutesByLanguage;
  final Map<String, int> workoutMinutesByActivity;

  const AnalyticsReport({
    required this.periodDays,
    required this.daily,
    required this.studyMinutes,
    required this.codingMinutes,
    required this.workoutMinutes,
    required this.averageSleepMinutes,
    required this.habitCompletionRate,
    required this.habitChecks,
    required this.habitsCompleted,
    required this.totalGoals,
    required this.completedGoals,
    required this.totalMilestones,
    required this.completedMilestones,
    required this.totalBooks,
    required this.completedBooks,
    required this.averageBookProgress,
    required this.activeProjects,
    required this.completedProjects,
    required this.totalTasks,
    required this.completedTasks,
    required this.journalEntries,
    required this.averageMood,
    required this.averageProductivity,
    required this.ratedJournalEntries,
    required this.pagesRead,
    required this.totalPagesTracked,
    required this.pagesReadBySubject,
    required this.workoutSets,
    required this.workoutReps,
    required this.workoutRounds,
    required this.averageWorkoutIntensity,
    required this.ratedWorkoutEntries,
    required this.studyMinutesBySubject,
    required this.codingMinutesByProject,
    required this.codingMinutesByTask,
    required this.codingMinutesByLanguage,
    required this.workoutMinutesByActivity,
  });

  double get goalCompletionRate =>
      totalGoals == 0 ? 0 : completedGoals / totalGoals;
  double get milestoneCompletionRate =>
      totalMilestones == 0 ? 0 : completedMilestones / totalMilestones;
  double get bookCompletionRate =>
      totalBooks == 0 ? 0 : completedBooks / totalBooks;
  double get taskCompletionRate =>
      totalTasks == 0 ? 0 : completedTasks / totalTasks;
}

class AnalyticsRepository {
  Future<AnalyticsReport> load({
    int days = 7,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final now=DateTime.now();
    final today=DateTime(now.year,now.month,now.day);
    final hasCustomRange=startDate!=null||endDate!=null;
    if(!hasCustomRange&&(days<7||days>365)){
      throw ArgumentError.value(days,'days','Must be between 7 and 365');
    }

    final firstDay=hasCustomRange
      ? DateTime((startDate??today.subtract(Duration(days:days-1))).year,
          (startDate??today.subtract(Duration(days:days-1))).month,
          (startDate??today.subtract(Duration(days:days-1))).day)
      : today.subtract(Duration(days:days-1));
    final lastDay=hasCustomRange
      ? DateTime((endDate??today).year,(endDate??today).month,(endDate??today).day)
      : today;
    final periodDays=inclusiveAnalyticsDays(firstDay,lastDay);
    if(lastDay.isAfter(today))throw ArgumentError('End date must not be in the future.');
    if(periodDays<1||periodDays>366)throw ArgumentError('Selected range must contain 1–366 days.');

    final db = await AppDatabase.instance.database;
    final firstKey = _dateKey(firstDay);
    final lastKey = _dateKey(lastDay);
    final daily = <String, DailyAnalytics>{};
    for (var i = 0; i < periodDays; i++) {
      final date = firstDay.add(Duration(days: i));
      daily[_dateKey(date)] = DailyAnalytics(date);
    }

    final studyRows = await db.query(
      'study_sessions',
      columns: ['starts_at', 'ends_at', 'subject', 'actual_minutes'],
      where: "status = 'completed'",
    );
    var studyMinutes = 0;
    final studyMinutesBySubject = <String, int>{};
    for (final row in studyRows) {
      final start = _parseDate(row['starts_at']);
      final end = _parseDate(row['ends_at']);
      if (start == null || end == null || !end.isAfter(start)) continue;
      final key = _dateKey(start);
      final scheduledMinutes=end.difference(start).inMinutes;
      final actualMinutes=(row['actual_minutes'] as num?)?.toInt();
      final minutes=calculateStudyDurationMinutes(scheduledMinutes,actualMinutes);
      if(minutes<0)continue;
      if (daily.containsKey(key)) {
        studyMinutes += minutes;
        daily[key]!.studyMinutes += minutes;
        final subject = (row['subject'] as String?)?.trim();
        final category = subject == null || subject.isEmpty ? 'Unassigned' : subject;
        studyMinutesBySubject[category] =
            (studyMinutesBySubject[category] ?? 0) + minutes;
      }
    }

    final workRows = await db.rawQuery(
      'SELECT w.start_at,w.end_at,w.language,p.title AS project_title,t.title AS task_title '
      'FROM work_logs w '
      'LEFT JOIN projects p ON p.id=w.project_id '
      'LEFT JOIN tasks t ON t.id=w.task_id '
      'WHERE w.end_at IS NOT NULL',
    );
    var codingMinutes = 0;
    final codingMinutesByProject=<String,int>{};
    final codingMinutesByTask=<String,int>{};
    final codingMinutesByLanguage=<String,int>{};
    for(final row in workRows){
      final start = _parseDate(row['start_at']);
      final end = _parseDate(row['end_at']);
      if (start == null || end == null || !end.isAfter(start)) continue;
      final key = _dateKey(start);
      final minutes = end.difference(start).inMinutes;
      if (daily.containsKey(key)) {
        codingMinutes += minutes;
        daily[key]!.codingMinutes += minutes;
        final project = (row['project_title'] as String?)?.trim();
        final category = project == null || project.isEmpty ? 'Unknown project' : project;
        codingMinutesByProject[category]=(codingMinutesByProject[category]??0)+minutes;
        final task=(row['task_title'] as String?)?.trim();
        final taskCategory=task==null||task.isEmpty?'General project work':task;
        codingMinutesByTask[taskCategory]=(codingMinutesByTask[taskCategory]??0)+minutes;
        final language=(row['language'] as String?)?.trim();
        final languageCategory=language==null||language.isEmpty?'Unspecified':language;
        codingMinutesByLanguage[languageCategory]=(codingMinutesByLanguage[languageCategory]??0)+minutes;
      }
    }

    final workoutRows = await db.query(
      'workouts',
      columns: ['date','duration_minutes','activity','sets','reps','rounds','intensity'],
    );
    var workoutMinutes=0;
    var workoutSets=0,workoutReps=0,workoutRounds=0,intensityTotal=0,intensityCount=0;
    var ratedWorkoutEntries=0;
    final workoutMinutesByActivity=<String,int>{};
    for(final row in workoutRows){
      final date = _parseDate(row['date']);
      if (date == null) continue;
      final minutes = (row['duration_minutes'] as num?)?.toInt() ?? 0;
      if (minutes < 0) continue;
      final key = _dateKey(date);
      if (daily.containsKey(key)) {
        workoutMinutes+=minutes;
        daily[key]!.workoutMinutes+=minutes;
        final sets=(row['sets'] as num?)?.toInt();
        final reps=(row['reps'] as num?)?.toInt();
        final rounds=(row['rounds'] as num?)?.toInt();
        final intensity=(row['intensity'] as num?)?.toInt();
        if(sets!=null)workoutSets+=sets;
        if(reps!=null)workoutReps+=reps*(sets??1);
        if(rounds!=null)workoutRounds+=rounds;
        if(intensity!=null&&intensity>=1&&intensity<=10){
          intensityTotal+=intensity;
          intensityCount++;
          ratedWorkoutEntries++;
        }
        final activity = (row['activity'] as String?)?.trim();
        final category = activity == null || activity.isEmpty ? 'Other' : activity;
        workoutMinutesByActivity[category] =
            (workoutMinutesByActivity[category] ?? 0) + minutes;
      }
    }

    final sleepRows = await db.query('sleep_logs');
    var sleepTotal = 0;
    var sleepCount = 0;
    for (final row in sleepRows) {
      final start = _parseDate(row['start_at']);
      final end = _parseDate(row['end_at']);
      if (start == null || end == null || !end.isAfter(start)) continue;
      final key = _dateKey(end);
      if (!daily.containsKey(key)) continue;
      final minutes = end.difference(start).inMinutes;
      daily[key]!.sleepMinutes += minutes;
      sleepTotal += minutes;
      sleepCount++;
    }

    final activeHabits = await db.query(
      'habits',
      columns: ['id'],
      where: 'archived = 0',
    );
    final activeHabitIds = activeHabits
        .map((row) => (row['id'] as num).toInt())
        .toSet();
    final habitRows = await db.query(
      'habit_logs',
      columns: ['habit_id', 'date', 'completed'],
      where: 'date >= ?',
      whereArgs: [firstKey],
    );
    var habitChecks = 0;
    var habitsCompleted = 0;
    for (final row in habitRows) {
      final habitId = (row['habit_id'] as num).toInt();
      if (!activeHabitIds.contains(habitId)) continue;
      final date = _parseDate(row['date']);
      if (date == null) continue;
      final key = _dateKey(date);
      if (!daily.containsKey(key)) continue;
      habitChecks++;
      daily[key]!.habitChecks++;
      if ((row['completed'] as num?)?.toInt() == 1) {
        habitsCompleted++;
        daily[key]!.habitsCompleted++;
      }
    }

    final goalRows = await db.query('goals', columns: ['status']);
    final completedGoals =
        goalRows.where((row) => row['status'] == 'completed').length;
    final milestoneRows = await db.query('milestones', columns: ['done']);
    final completedMilestones =
        milestoneRows.where((row) => row['done'] == 1).length;

    final bookRows = await db.query('books', columns: ['progress','total_pages','current_page','subject']);
    var pagesRead=0,totalPagesTracked=0;
    final pagesReadBySubject=<String,int>{};
    for(final row in bookRows){
      final total=(row['total_pages'] as num?)?.toInt();
      final current=(row['current_page'] as num?)?.toInt()??0;
      if(total==null||total<=0)continue;
      final bounded=current.clamp(0,total).toInt();
      pagesRead+=bounded;
      totalPagesTracked+=total;
      final subject=(row['subject'] as String?)?.trim();
      final key=subject==null||subject.isEmpty?'Uncategorised':subject;
      pagesReadBySubject[key]=(pagesReadBySubject[key]??0)+bounded;
    }
    final totalBooks = bookRows.length;
    final bookProgressTotal = bookRows.fold<double>(
      0,
      (sum, row) => sum + ((row['progress'] as num?)?.toDouble() ?? 0.0),
    );
    final completedBooks = bookRows
        .where((row) => ((row['progress'] as num?)?.toDouble() ?? 0) >= 1)
        .length;

    final projectRows = await db.query('projects', columns: ['status']);
    final activeProjects =
        projectRows.where((row) => row['status'] == 'active').length;
    final completedProjects =
        projectRows.where((row) => row['status'] == 'completed').length;
    final taskRows = await db.query('tasks', columns: ['status']);
    final completedTasks =
        taskRows.where((row) => row['status'] == 'done').length;

    final journalRows = await db.query(
      'journal',
      columns: ['id','mood','productivity'],
      where: 'date BETWEEN ? AND ?',
      whereArgs: [firstKey, lastKey],
    );
    var moodTotal=0, moodCount=0, productivityTotal=0, productivityCount=0, ratedJournalEntries=0;
    for(final row in journalRows){
      final mood=(row['mood'] as num?)?.toInt();
      final productivity=(row['productivity'] as num?)?.toInt();
      if((mood!=null&&mood>=1&&mood<=5)||(productivity!=null&&productivity>=1&&productivity<=5))ratedJournalEntries++;
      if(mood!=null&&mood>=1&&mood<=5){moodTotal+=mood;moodCount++;}
      if(productivity!=null&&productivity>=1&&productivity<=5){productivityTotal+=productivity;productivityCount++;}
    }

    final habitRate =
        habitChecks == 0 ? 0.0 : habitsCompleted / habitChecks;
    return AnalyticsReport(
      periodDays: periodDays,
      daily: daily.values.toList(),
      studyMinutes: studyMinutes,
      codingMinutes: codingMinutes,
      workoutMinutes: workoutMinutes,
      averageSleepMinutes:
          sleepCount == 0 ? 0 : (sleepTotal / sleepCount).round(),
      habitCompletionRate: habitRate,
      habitChecks: habitChecks,
      habitsCompleted: habitsCompleted,
      totalGoals: goalRows.length,
      completedGoals: completedGoals,
      totalMilestones: milestoneRows.length,
      completedMilestones: completedMilestones,
      totalBooks: totalBooks,
      completedBooks: completedBooks,
      averageBookProgress:
          totalBooks == 0 ? 0 : bookProgressTotal / totalBooks,
      activeProjects: activeProjects,
      completedProjects: completedProjects,
      totalTasks: taskRows.length,
      completedTasks: completedTasks,
      journalEntries: journalRows.length,
      averageMood: moodCount==0?0:moodTotal/moodCount,
      averageProductivity: productivityCount==0?0:productivityTotal/productivityCount,
      ratedJournalEntries: ratedJournalEntries,
      pagesRead:pagesRead,
      totalPagesTracked:totalPagesTracked,
      pagesReadBySubject:pagesReadBySubject,
      workoutSets:workoutSets,
      workoutReps:workoutReps,
      workoutRounds:workoutRounds,
      averageWorkoutIntensity:intensityCount==0?0:intensityTotal/intensityCount,
      ratedWorkoutEntries:ratedWorkoutEntries,
      studyMinutesBySubject: studyMinutesBySubject,
      codingMinutesByProject: codingMinutesByProject,
      codingMinutesByTask:codingMinutesByTask,
      codingMinutesByLanguage:codingMinutesByLanguage,
      workoutMinutesByActivity: workoutMinutesByActivity,
    );
  }
}
