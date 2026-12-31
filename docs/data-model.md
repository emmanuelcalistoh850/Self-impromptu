# Local data model (proposed)
Use SQLite with foreign keys enabled and versioned migrations.
All IDs are local integers; timestamps are UTC ISO 8601, display in local time.
Store calendar dates separately for daily recurring records.

- study_sessions: id, title, subject, starts_at, ends_at, status
- books: id, title, format, relative_path, progress
- habits: id, title, frequency, archived
- habit_logs: id, habit_id, date, completed; unique(habit_id,date)
- workouts: id, date, activity, duration_minutes, notes
- sleep_logs: id, start_at, end_at, notes
- projects: id, title, status
- tasks: id, project_id, title, due_at, status
- work_logs: id, project_id, start_at, end_at
- goals: id, title, target_date, status
- journal: id, date, content
- settings: key, value

Use transactions for multi-table writes and restore. Back up both database and document files with a format version. Validate backups before replacement.
