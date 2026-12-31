# Phase 8: Goals and journal

## Implemented
- Local goals with category, priority, period, target date, notes and status.
- Goal editing without removing linked milestones.
- Milestone creation and completion; progress derived from milestone counts.
- Journal entries with reflections, achievements, lessons and tomorrow's priorities.
- Optional 1–5 mood and productivity ratings, with edit and delete actions.
- All data remains on-device in SQLite and is usable offline.

## Database migration
Database version 4 adds nullable, constrained mood and productivity columns to the journal table. Existing journal entries retain their content and receive null ratings. The versioned migration runs after the version 3 goals/journal migration on fresh installs and upgrades.

## Acceptance checks
1. Create and edit a goal, including category, priority, period, target date and notes.
2. Add milestones, toggle them and verify goal progress after restart.
3. Change goal status and verify the update is persisted.
4. Create, edit and delete a journal entry.
5. Save mood and productivity ratings from 1–5; clear either rating independently.
6. Confirm existing entries without ratings still display correctly.
7. Verify all workflows offline and confirm version 3 data is retained after the version 4 upgrade.
8. Run Flutter analysis and automated tests; install the resulting APK and verify the theme and narrow-screen layout.

## Remaining
- Optional links between journal entries and goals/projects/workouts.
- Mood and productivity trend charts in Analytics.
- CSV export and final device verification.

This phase is not signed off until the upgrade and device acceptance checks have passed.
