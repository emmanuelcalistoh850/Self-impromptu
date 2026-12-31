# Phase 9 — Integrated analytics and reporting

## Implemented
- Local, read-only aggregation from the SQLite database.
- Selectable 7-day and 30-day activity views, including today.
- Daily grouped activity chart for study, programming, workout and sleep records.
- Period breakdowns of study by subject, programming by project and exercise by activity.
- Study, coding, workout and recorded-sleep summary metrics.
- Habit check-in completion rate and all-time goal, milestone, book, project and task progress.
- Journal-entry count plus average mood and productivity ratings for rated entries in the selected period.
- CSV export through the Android share sheet. The report contains period totals, daily activity rows and rating averages.
- Pull-to-refresh and a retry state when local data cannot be loaded.

## Metric definitions and limitations
- Study minutes use the actual duration recorded when a session is completed, attributed to the local start date. Existing sessions without an actual-duration value fall back to their planned duration.
- Programming minutes include stopped work logs only; active timers are excluded.
- Workout minutes use recorded duration in the selected local date range.
- Average sleep is the mean of valid recorded sleep entries ending within the selected range, not a per-calendar-day average.
- Habit percentage uses saved check-ins for active habits only; missing check-ins are not failures.
- Mood and productivity averages use only non-null 1–5 journal ratings in the selected period. Unrated entries are excluded.
- Reading progress and completion rates for goals, milestones, projects and tasks are all-time figures.

## Files
- `lib/core/analytics/analytics_repository.dart`
- `lib/features/analytics/analytics_page.dart`
- `test/core/analytics/analytics_report_test.dart`
- `pubspec.yaml`

The CSV share workflow uses the Android system share sheet; it does not upload data to a server. A user chooses the receiving app.

## Acceptance checks
1. Run `flutter pub get`, `flutter analyze` and `flutter test`.
2. Verify 7-day and 30-day totals against hand-calculated data.
3. Confirm date attribution for UTC study timestamps and local workout/sleep dates.
4. Verify active coding timers are excluded until stopped.
5. Verify null mood/productivity values do not distort averages.
6. Export CSV and confirm it opens in a spreadsheet application with correct headers, escaping and values.
7. Confirm Analytics refreshes and works in airplane mode.
8. Inspect long labels, chart scrolling and theme contrast on the target Android phone.

## Remaining
- Manual duration capture is available when completing sessions; a live stopwatch remains a future enhancement.
- Book subject/page-level reading records.
- Exercise sets, repetitions, rounds and intensity.
- Programming language/task metadata.
- Advanced date-range filters and comparison charts.
- Populated-data reconciliation and target-device visual verification.

This phase is not signed off until automated checks and Android acceptance checks pass.
