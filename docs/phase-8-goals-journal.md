# Phase 8 — Goals and journal

## Implemented
- Local goals with category, priority, period, target date, notes and status.
- Edit goals without removing their existing milestones.
- Add and complete milestones; goal progress is derived from milestone completion.
- Journal entries with reflections, achievements, lessons learned and tomorrow's priorities.
- Optional 1–5 mood and productivity ratings; ratings can be independently cleared.
- Edit and delete journal entries.
- Local SQLite storage; all workflows function offline.
- Analytics averages non-null mood/productivity ratings over the selected 7-, 30-, 90- or 365-day reporting period.
- Analytics CSV export includes journal rating summaries.

## Database migrations
- v3 adds goal metadata, milestones and journal sections.
- v4 adds nullable mood and productivity ratings constrained to 1–5.
- v6 adds fitness and habit targets; it does not alter goal/journal records.

Existing goals, milestones and journal content must remain intact through upgrades.

## Acceptance checks
1. Upgrade existing v3 and v4 databases and verify records remain after v6.
2. Create and edit goals including notes, category, priority, period and target date.
3. Add milestones, toggle completion and verify progress after restart.
4. Change goal status and verify persistence.
5. Create, edit and delete journal entries.
6. Save 1–5 mood and productivity ratings; clear either independently.
7. Confirm old unrated entries continue to display and do not affect averages.
8. Verify analytics rating averages and CSV output against known sample records.
9. Verify all workflows offline and inspect the navy/red theme on Android.

## Remaining optional enhancements
- Direct links from journal entries to specific goals, projects or workouts.
- Mood/productivity trend charts. Current Analytics reports period averages, not daily rating graphs.
- Device verification and release acceptance.

The local goal/journal workflows are implemented; final phase acceptance still requires on-device testing.
