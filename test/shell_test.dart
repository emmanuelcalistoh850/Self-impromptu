import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/main.dart';
import 'package:self_impromptu/features/study/study_page.dart';

void main() {
  testWidgets('Navigation switches sections', (tester) async {
    await tester.pumpWidget(const SelfImpromptuApp());
    expect(find.text('Daily overview'), findsOneWidget);
    await tester.tap(find.text('Study'));
    await tester.pump();
    expect(find.byType(StudyPage), findsOneWidget);
  });
}
