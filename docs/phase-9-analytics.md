# Phase 9 — Integrated analytics and reporting

## Implemented
- Local read-only aggregation from SQLite.
- Preset 7-, 30-, 90- and 365-day views plus a custom date range of up to 366 days.
- Daily grouped activity chart for study, programming, workout and sleep records.
- Period breakdowns of study by subject, programming by project and exercise by activity.
- Actual study-duration metrics with legacy planned-duration fallback.
- Coding time from stopped work logs; active timers are excluded. Coding time is grouped by project, optional task and optional language/tool.
- Exercise time, sets, repetitions, rounds and average self-rated intensity from recorded workouts.
- Sleep duration averages from valid sleep entries.
- Habit check-in completion rate and all-time goal, milestone, book, project and task progress.
- Mood and productivity averages from optional journal ratings.
- Book completion/progress and page-position totals by subject for books with page counts.
- CSV export through Android's system share sheet; no server upload is performed.
- Pull-to-refresh and retry state.

## Metric definitions and limitations
- Study minutes are the manually recorded actual duration for completed sessions; legacy sessions without that value use their scheduled duration.
- Programming minutes include stopped work logs only; a running timer is excluded until stopped. Work sessions may be tagged at timer start with task, language/tool and description; untagged sessions are grouped under general work or unspecified language.
- Workout duration, volume and intensity use records with a start date inside the selected period. Repetitions are multiplied by sets when a set count is present; otherwise the recorded repetitions are counted once.
- Sleep averages use valid records ending within the selected period, not an average per calendar day.
- Habit rate uses saved check-ins for active habits only; missing check-ins are not treated as failures.
- Mood, productivity and exercise-intensity averages exclude null ratings.
- Reading page totals are all-time sums of current page positions for books with a known total-page count. They are not a daily page-turn history.
- Reading progress and completion rates for goals, milestones, projects and tasks are all-time figures.

## Files
- `lib/core/analytics/analytics_repository.dart`
- `lib/features/analytics/analytics_page.dart`
- `test/core/analytics/analytics_report_test.dart`

## Acceptance checks
1. Run Flutter analysis and automated tests.
2. Verify 7-day and 30-day totals against hand-calculated sample records.
3. Confirm date attribution for UTC study timestamps and local workout/sleep dates.
4. Verify active coding timers are excluded until stopped.
5. Check actual study minutes override planned duration; legacy data uses planned fallback.
6. Verify null ratings do not distort mood, productivity or intensity averages.
7. Enter book page counts and current pages; reconcile page totals and subject breakdowns.
8. Log exercise with sets/reps/rounds/intensity; reconcile analytics and CSV.
9. Export CSV and confirm it opens in a spreadsheet application with valid headers, escaping and values.
10. Confirm Analytics refreshes and works in airplane mode.
11. Inspect long labels, chart scrolling and theme contrast on the target Android phone.

## Remaining limitations
- Period-over-period comparison charts are not implemented.
- Task/language tags are optional and must be selected when the timer starts.
- Page totals record current positions rather than a timestamped daily reading history.
- Data reconciliation and target-device visual verification remain release acceptance items.

This phase is implementation-complete for the supported metrics; physical-device acceptance is still required.
