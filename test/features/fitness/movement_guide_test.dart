import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/fitness/movement_guide.dart';

void main() {
  testWidgets('schematic guides render and unknown keys remain empty', (tester) async {
    for (final key in ['bodyweight_squat', 'push_up', 'forearm_plank', 'wall_sit', 'unknown']) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
        child: MovementGuide(exerciseKey: key),
      ))));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Movement sequence'), key == 'unknown' ? findsNothing : findsOneWidget);
    }
  });
}
