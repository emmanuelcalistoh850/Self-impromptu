import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/core/analytics/analytics_repository.dart';

AnalyticsReport report({
  int totalGoals = 0,
  int completedGoals = 0,
  int totalMilestones = 0,
  int completedMilestones = 0,
  int totalBooks = 0,
  int completedBooks = 0,
  double averageBookProgress = 0,
  int totalTasks = 0,
  int completedTasks = 0,
  double averageMood = 0,
  double averageProductivity = 0,
  int ratedJournalEntries = 0,
  int pagesRead = 0,
  int totalPagesTracked = 0,
  Map<String,int> pagesReadBySubject = const {},
  int workoutSets = 0,
  int workoutReps = 0,
  int workoutRounds = 0,
  double averageWorkoutIntensity = 0,
  int ratedWorkoutEntries = 0,
  Map<String,int> codingMinutesByProject = const {},
  Map<String,int> codingMinutesByTask = const {},
  Map<String,int> codingMinutesByLanguage = const {},
}) => AnalyticsReport(
  periodDays: 7,
  daily: [DailyAnalytics(DateTime(2026, 12, 31))],
  studyMinutes: 0,
  codingMinutes: 0,
  workoutMinutes: 0,
  averageSleepMinutes: 0,
  habitCompletionRate: 0,
  habitChecks: 0,
  habitsCompleted: 0,
  totalGoals: totalGoals,
  completedGoals: completedGoals,
  totalMilestones: totalMilestones,
  completedMilestones: completedMilestones,
  totalBooks: totalBooks,
  completedBooks: completedBooks,
  averageBookProgress: averageBookProgress,
  activeProjects: 0,
  completedProjects: 0,
  totalTasks: totalTasks,
  completedTasks: completedTasks,
  journalEntries: 0,
  averageMood: averageMood,
  averageProductivity: averageProductivity,
  ratedJournalEntries: ratedJournalEntries,
  pagesRead:pagesRead,
  totalPagesTracked:totalPagesTracked,
  pagesReadBySubject:pagesReadBySubject,
  workoutSets:workoutSets,
  workoutReps:workoutReps,
  workoutRounds:workoutRounds,
  averageWorkoutIntensity:averageWorkoutIntensity,
  ratedWorkoutEntries:ratedWorkoutEntries,
  studyMinutesBySubject: const {},
  codingMinutesByProject:codingMinutesByProject,
  codingMinutesByTask:codingMinutesByTask,
  codingMinutesByLanguage:codingMinutesByLanguage,
  workoutMinutesByActivity: const {},
);

void main() {
  group('Analytics date range calculation', () {
    test('counts both start and end dates', () {
      expect(inclusiveAnalyticsDays(DateTime(2026,12,1),DateTime(2026,12,7)),7);
    });
    test('same-day range contains one day', () {
      expect(inclusiveAnalyticsDays(DateTime(2026,12,31,10),DateTime(2026,12,31,23)),1);
    });
    test('rejects a reversed date range', () {
      expect(()=>inclusiveAnalyticsDays(DateTime(2026,12,8),DateTime(2026,12,7)),throwsArgumentError);
    });
  });

  group('Study duration calculation', () {
    test('uses actual minutes when available', () {
      expect(calculateStudyDurationMinutes(60, 42), 42);
    });
    test('falls back to planned minutes for legacy sessions', () {
      expect(calculateStudyDurationMinutes(60, null), 60);
    });
    test('preserves an actual zero-minute result', () {
      expect(calculateStudyDurationMinutes(60, 0), 0);
    });
  });

  group('AnalyticsReport rates', () {
    test('calculates completion ratios from stored counts', () {
      final value = report(
        totalGoals: 4,
        completedGoals: 2,
        totalMilestones: 5,
        completedMilestones: 3,
        totalBooks: 4,
        completedBooks: 1,
        averageBookProgress: 0.625,
        totalTasks: 10,
        completedTasks: 7,
        averageMood: 4.2,
        averageProductivity: 3.8,
        ratedJournalEntries: 5,
        pagesRead: 120,
        totalPagesTracked: 400,
        pagesReadBySubject: const {'Programming': 80, 'Business': 40},
        workoutSets: 15,
        workoutReps: 150,
        workoutRounds: 6,
        averageWorkoutIntensity: 7.5,
        ratedWorkoutEntries: 3,
        codingMinutesByProject:const {'Self Impromptu':120},
        codingMinutesByTask:const {'Analytics':75},
        codingMinutesByLanguage:const {'Dart':90},
      );

      expect(value.goalCompletionRate, 0.5);
      expect(value.milestoneCompletionRate, 0.6);
      expect(value.bookCompletionRate, 0.25);
      expect(value.taskCompletionRate, 0.7);
      expect(value.averageBookProgress, 0.625);
      expect(value.averageMood, 4.2);
      expect(value.averageProductivity, 3.8);
      expect(value.ratedJournalEntries, 5);
      expect(value.pagesRead, 120);
      expect(value.totalPagesTracked, 400);
      expect(value.pagesReadBySubject['Programming'], 80);
      expect(value.workoutSets, 15);
      expect(value.workoutReps, 150);
      expect(value.workoutRounds, 6);
      expect(value.averageWorkoutIntensity, 7.5);
      expect(value.ratedWorkoutEntries, 3);
      expect(value.codingMinutesByProject['Self Impromptu'],120);
      expect(value.codingMinutesByTask['Analytics'],75);
      expect(value.codingMinutesByLanguage['Dart'],90);
    });

    test('returns zero when a category has no records', () {
      final value = report();

      expect(value.goalCompletionRate, 0);
      expect(value.milestoneCompletionRate, 0);
      expect(value.bookCompletionRate, 0);
      expect(value.taskCompletionRate, 0);
    });
  });
}
