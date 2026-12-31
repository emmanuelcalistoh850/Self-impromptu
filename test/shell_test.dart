import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/main.dart';

void main() {
  testWidgets('Navigation switches sections', (tester) async {
    await tester.pumpWidget(const SelfImpromptuApp());
    expect(find.text('Daily overview'), findsOneWidget);
    await tester.tap(find.text('Study'));
    await tester.pumpAndSettle();
    expect(find.text('Study module — coming in a later phase'), findsOneWidget);
  });
}
