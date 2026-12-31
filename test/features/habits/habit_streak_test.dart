import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/fitness/fitness_page.dart' show dayKey;
import 'package:self_impromptu/features/habits/habits_page.dart' show calculateCurrentHabitStreak, habitMonthlyTarget;

void main() {
  group('habitMonthlyTarget', () {
    test('projects the weekly goal across 30 days', () {
      expect(habitMonthlyTarget(1),4);
      expect(habitMonthlyTarget(3),13);
      expect(habitMonthlyTarget(7),30);
    });
  });

  group('calculateCurrentHabitStreak', () {
    test('counts consecutive completed days including today', () {
      final today=DateTime(2026,12,31);
      final days={
        dayKey(today),
        dayKey(today.subtract(const Duration(days:1))),
        dayKey(today.subtract(const Duration(days:2))),
      };
      expect(calculateCurrentHabitStreak(days,today),3);
    });

    test('continues from yesterday when today is not yet completed', () {
      final today=DateTime(2026,12,31);
      final days={
        dayKey(today.subtract(const Duration(days:1))),
        dayKey(today.subtract(const Duration(days:2))),
      };
      expect(calculateCurrentHabitStreak(days,today),2);
    });

    test('resets after a missed day', () {
      final today=DateTime(2026,12,31);
      final days={
        dayKey(today),
        dayKey(today.subtract(const Duration(days:2))),
        dayKey(today.subtract(const Duration(days:3))),
      };
      expect(calculateCurrentHabitStreak(days,today),1);
    });

    test('returns zero when neither today nor yesterday was completed', () {
      final today=DateTime(2026,12,31);
      final days={dayKey(today.subtract(const Duration(days:3)))};
      expect(calculateCurrentHabitStreak(days,today),0);
    });
  });
}
