import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/fitness/fitness_progress_repository.dart';

void main() {
  group('Fitness measurement validation', () {
    test('accepts plausible weight and waist values', () {
      expect(FitnessProgressRepository.validateMeasurement('body_weight', 70.5), isNull);
      expect(FitnessProgressRepository.validateMeasurement('waist', 82), isNull);
    });
    test('rejects out-of-range and non-finite values', () {
      expect(FitnessProgressRepository.validateMeasurement('body_weight', 0), isNotNull);
      expect(FitnessProgressRepository.validateMeasurement('waist', 500), isNotNull);
      expect(FitnessProgressRepository.validateMeasurement('body_weight', double.nan), isNotNull);
    });
    test('calculates Monday as the weekly weight anchor', () {
      expect(FitnessProgressRepository.weekStart(DateTime(2027, 1, 2)), '2026-12-28');
      expect(FitnessProgressRepository.weekStart(DateTime(2027, 1, 4)), '2027-01-04');
    });
  });
  group('Fitness benchmark validation', () {
    test('accepts valid benchmark results', () {
      expect(FitnessProgressRepository.validateBenchmark('pushups_max', 20), isNull);
      expect(FitnessProgressRepository.validateBenchmark('plank_seconds', 60), isNull);
      expect(FitnessProgressRepository.validateBenchmark('squat_60s_reps', 40), isNull);
      expect(FitnessProgressRepository.validateBenchmark('combat_rounds', 3), isNull);
    });
    test('rejects zero, negative, excessive and unknown values', () {
      expect(FitnessProgressRepository.validateBenchmark('pushups_max', 0), isNotNull);
      expect(FitnessProgressRepository.validateBenchmark('plank_seconds', 4000), isNotNull);
      expect(FitnessProgressRepository.validateBenchmark('unknown', 1), isNotNull);
    });
  });
}