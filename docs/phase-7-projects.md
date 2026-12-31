# Phase 7 — Projects, task management and programming time

## Implemented
- Create projects with notes; change status (active, completed, archived).
- Project board grouped into open, doing and done; task priority and optional deadline.
- Edit task title, priority and deadline; add and toggle subtasks.
- Project cards display task completion, overdue open tasks and total tracked time.
- One running project timer across all projects; it survives app restart.
- Starting a timer can optionally tag a task, programming language/tool and work description.
- Task tags are validated against the active project; timer still works for general project work.
- Project Time tab summarizes each project's recorded time and shows individual work-log entries.
- Unfinished task deadline reminders are configured in Phase 10 and suppressed for completed/archived projects.
- Analytics reports coding time by project, task and programming language.
- SQLite schema v2 adds project metadata; schema v7 adds nullable task association and language/description to work logs.

## Acceptance checks
1. Upgrade older database versions and confirm existing study, habit and project records remain.
2. Create a project and tasks with different priorities and deadlines.
3. Move tasks through board states; verify progress, overdue count and deadline reminder refresh.
4. Add/edit task details and create/toggle subtasks.
5. Start a timer with a selected task, language and description; verify they persist after restart.
6. Start general project work without task/language; verify timer remains usable.
7. Attempt to start another timer while one is running; confirm rejection.
8. Change project notes/status; verify persistence and reminder suppression for completed or archived projects.
9. Confirm Analytics coding totals reconcile to stopped work logs by project, task and language.
10. Inspect navy/red theme and scrolling on a small Android display.

## Remaining limitations
- A running timer can be tagged at start, but changing its task/language after it has been started is not supported.
- Android timer continuity and reminder delivery require target-device verification.
