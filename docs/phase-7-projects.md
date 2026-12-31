# Phase 7 — Projects and tasks

## Navigation
Projects opens the local project list. Select a project for Board, Time and Notes tabs.

## Implemented
- Create projects with notes; change status (active, completed, archived).
- Task completion progress on project cards.
- Board grouped into open, doing and done; task priority and optional deadline.
- Task detail with subtasks and completion checkboxes.
- Project time logging with one running timer across all projects; timer survives app restart.
- SQLite schema v2 migration adds priority, notes and subtasks without dropping v1 data.

## Acceptance checks
1. Upgrade from v1 and confirm existing study, habit and project records remain.
2. Create a project, add tasks with different priorities and deadlines.
3. Move tasks through board states; verify project progress.
4. Add and toggle subtasks.
5. Start a timer, restart the app, stop the timer and inspect time history.
6. Attempt to start another timer while one is running; confirm rejection.
7. Change project notes and status; verify persistence after restart.
8. Inspect navy/red theme and scrolling on a small Android display.

## Remaining
Task editing, deadline alerts, overdue summaries, time totals and completion reports are not yet implemented. Android compilation and runtime verification remain outstanding. No APK has been built for this phase.
