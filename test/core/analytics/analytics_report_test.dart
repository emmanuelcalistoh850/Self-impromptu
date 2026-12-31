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
  studyMinutesBySubject: const {},
  codingMinutesByProject: const {},
  workoutMinutesByActivity: const {},
);

void main() {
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
      );

      expect(value.goalCompletionRate, 0.5);
      expect(value.milestoneCompletionRate, 0.6);
      expect(value.bookCompletionRate, 0.25);
      expect(value.taskCompletionRate, 0.7);
      expect(value.averageBookProgress, 0.625);
      expect(value.averageMood, 4.2);
      expect(value.averageProductivity, 3.8);
      expect(value.ratedJournalEntries, 5);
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
