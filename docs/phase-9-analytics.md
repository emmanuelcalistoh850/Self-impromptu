# Phase 9 — Integrated analytics and reporting

## Scope implemented

- Local, read-only aggregation from the SQLite database.
- Selectable 7-day and 30-day activity views (including today).
- Daily grouped bars for study, programming, workout and sleep records.
- Period breakdowns of study time by subject, programming time by project, and exercise time by activity.
- Study, coding, workout and recorded-sleep summary metrics.
- Habit check-in completion rate.
- Average book progress and completed-book count.
- Goal and milestone completion.
- Project and task status summaries.
- Journal-entry count for the selected period.
- Pull-to-refresh and a retry state when local data cannot be loaded.
- Analytics entry point under More.

## Metric definitions

| Metric | Source and calculation |
| --- | --- |
| Study minutes | Duration between starts_at and ends_at for study_sessions marked completed, attributed to the local start date. This is the scheduled session duration, not a measured stopwatch duration. |
| Programming minutes | Duration of work_logs with a non-null end_at, attributed to the local start date. Currently running timers are excluded. |
| Workout minutes | Sum of workouts.duration_minutes in the selected local date range. |
| Average sleep | Mean duration of valid sleep_logs whose end date falls in the selected local date range. It is per logged sleep record, not per calendar day. |
| Habit percentage | Completed saved habit_logs divided by saved check-ins for currently active habits. Missing check-ins are excluded, not counted as misses. |
| Reading progress | Mean books.progress across all books. This is an all-time library metric. |
| Goal completion | Goals with status completed divided by all goals. All-time. |
| Milestone progress | Milestones with done = 1 divided by all milestones. All-time. |
| Task completion | Tasks with status done divided by all tasks. All-time. |
| Journal entries | Journal records dated within the selected period. |

The UI explicitly labels all-time metrics and the limitations of study, sleep, habit and timer data. Empty categories display a no-data state rather than implying a measured zero rate.

## Files added or updated

- `lib/core/analytics/analytics_repository.dart`
- `lib/features/analytics/analytics_page.dart`
- `.github/workflows/test.yml`
- `lib/app/shell.dart`
- `test/core/analytics/analytics_report_test.dart`

No additional package dependencies were introduced. The activity chart is rendered with Flutter widgets and theme colours.

## Verification status

Unit tests were added for completion-rate calculations and zero-record categories. A GitHub Actions workflow now runs Flutter analysis and tests on pushes and pull requests. The first check exposed and led to a fix for a missing SQLite import in the existing habit screen. The initial runs failed before tests could execute; a subsequent run is required to confirm the corrected code. The repository currently does not contain an Android platform scaffold; an APK build, visual check on the target phone, populated-database reconciliation and performance test are still required before this phase can be signed off.

## Acceptance checklist

- [ ] `flutter pub get`
- [ ] `flutter analyze` has no errors.
- [ ] `flutter test` passes.
- [ ] Analytics opens from More and refreshes without a network connection.
- [ ] 7-day and 30-day totals match hand-calculated test records.
- [ ] UTC study timestamps and local workout/sleep timestamps appear on the intended local dates.
- [ ] A running coding timer is excluded until stopped.
- [ ] Empty tables render without division-by-zero or misleading percentages.
- [ ] Long date ranges remain usable on a narrow Android screen.
- [ ] Dark and light themes remain legible on the target device.

## Known follow-up work

- Add manual study duration tracking so study time can be measured rather than inferred from scheduled slots.
- Add book-to-subject relationships and page-level reading records before reporting pages read per subject; the current books table stores only a progress fraction.
- Add exercise set/repetition/round/intensity fields before reporting strength volume or personal records.
- Add mood/productivity fields only after the journal data model and entry UI support those inputs.
- Add programming language and task metadata to coding sessions for richer breakdowns.
- Add exportable CSV reports and comparison charts.
- Consider date-range filtering in SQL if local history becomes large.
