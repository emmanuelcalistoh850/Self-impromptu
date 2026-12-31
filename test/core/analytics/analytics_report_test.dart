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
  studyMinutesBySubject: const {},
  codingMinutesByProject: const {},
  workoutMinutesByActivity: const {},
);

void main() {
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
      );

      expect(value.goalCompletionRate, 0.5);
      expect(value.milestoneCompletionRate, 0.6);
      expect(value.bookCompletionRate, 0.25);
      expect(value.taskCompletionRate, 0.7);
      expect(value.averageBookProgress, 0.625);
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
