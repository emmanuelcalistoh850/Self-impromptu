# Phase 7 — Projects, task management and programming time

## Navigation
Projects opens the local project list. Select a project for Board, Time and Notes tabs.

## Implemented
- Create projects with notes; change status (active, completed, archived).
- Project board grouped into open, doing and done; task priority and optional deadline.
- Edit task title, priority and deadline; add and toggle subtasks.
- Project cards display task completion, overdue open tasks and total tracked time.
- One running project timer across all projects; it survives app restart.
- Project Time tab summarizes each project's recorded time and shows individual work-log entries.
- Unfinished task deadline reminders are configured in Phase 10 and are suppressed for completed/archived projects.
- Analytics reports all-time task completion plus period coding time by project.
- SQLite schema v2 migration adds priority, notes and subtasks without dropping v1 data.

## Acceptance checks
1. Upgrade from v1 and confirm existing study, habit and project records remain.
2. Create a project and tasks with different priorities and deadlines.
3. Move tasks through board states; verify progress, overdue count and deadline reminder refresh.
4. Add/edit task details and create/toggle subtasks.
5. Start a timer, restart the app, stop it and inspect time history and project card total.
6. Attempt to start another timer while one is running; confirm rejection.
7. Change project notes/status; verify persistence and reminder suppression for completed or archived projects.
8. Confirm Analytics coding totals reconcile to completed work logs.
9. Inspect navy/red theme and scrolling on a small Android display.

## Remaining limitations
- Timer entries are attributed to a project; task-level and programming-language tagging is not yet recorded.
- Android timer continuity and reminder delivery require target-device verification.
