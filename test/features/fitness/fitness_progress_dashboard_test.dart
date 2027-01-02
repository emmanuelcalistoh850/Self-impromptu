import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/fitness/fitness_progress_dashboard.dart';

void main() {
  test('dashboard groups workouts into Monday-based calendar weeks', () {
    expect(FitnessProgressDashboard.weekStartKey(DateTime(2027, 1, 2)), '2026-12-28');
    expect(FitnessProgressDashboard.weekStartKey(DateTime(2027, 1, 4)), '2027-01-04');
  });
}
