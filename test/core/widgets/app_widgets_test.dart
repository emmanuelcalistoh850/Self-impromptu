import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/core/theme/app_theme.dart';
import 'package:self_impromptu/core/widgets/app_widgets.dart';

void main() {
  testWidgets('workspace components remain usable on a narrow screen with large text',
      (tester) async {
    await tester.view.setPhysicalSize(const Size(360, 800));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.4),
          ),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                AppPageHeader(
                  eyebrow: 'LEARN',
                  title: 'Study planner',
                  subtitle: 'Plan sessions and review actual study time.',
                  icon: Icons.school_outlined,
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppMetricCard(
                        label: 'Completed sessions',
                        value: '12',
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: AppMetricCard(
                        label: 'Actual study minutes',
                        value: '185',
                        icon: Icons.timer_outlined,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                AppStatusChip(label: 'In progress', status: 'doing'),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Study planner'), findsOneWidget);
    expect(find.text('185'), findsOneWidget);
  });

  testWidgets('empty state primary action invokes its callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Your library is empty',
            message: 'Import a PDF or EPUB to start reading.',
            actionLabel: 'Import a book',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Import a book'));
    await tester.pump();
    expect(tapped, isTrue);
  });
}
