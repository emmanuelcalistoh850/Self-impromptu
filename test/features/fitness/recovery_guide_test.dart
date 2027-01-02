import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/fitness/recovery_guide.dart';

void main() {
  test('sleep average excludes invalid, future and old records', () {
    final now = DateTime(2027, 1, 2, 12);
    final logs = <Map<String, Object?>>[
      {'start_at':'2027-01-01T23:00:00','end_at':'2027-01-02T07:00:00'},
      {'start_at':'2026-12-31T23:00:00','end_at':'2027-01-01T05:00:00'},
      {'start_at':'bad','end_at':'bad'},
      {'start_at':'2026-12-01T00:00:00','end_at':'2026-12-01T08:00:00'},
      {'start_at':'2027-01-02T13:00:00','end_at':'2027-01-02T15:00:00'},
    ];
    expect(RecoveryGuide.averageHours(logs, now), 7);
    expect(RecoveryGuide.averageHours([], now), isNull);
  });
}
