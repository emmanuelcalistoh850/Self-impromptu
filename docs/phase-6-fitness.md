# Phase 6 — Fitness, recovery and habits

## Starter weekly programme
| Day | Activity | Suggested duration |
| --- | --- | --- |
| Monday | Full-body strength | 40 min |
| Tuesday | Supervised self-defence | 60 min |
| Wednesday | Cardio and mobility | 35 min |
| Thursday | Full-body strength | 40 min |
| Friday | Supervised self-defence | 60 min |
| Saturday | Endurance and flexibility | 45 min |
| Sunday | Recovery / rest | Optional |

The programme is a starter template and can be edited in the app. Adjust durations to current ability and recovery. Self-defence training should prioritize awareness, de-escalation and escape, with qualified supervision.

## Implemented
- Editable seven-day weekly programme, stored locally in SQLite settings.
- Workout create/edit/delete with activity, date, minutes, notes, sets, repetitions, rounds and intensity (1–10).
- Local workout history and daily recorded-minute summary.
- Sleep record create/edit/delete with overnight start/end, optional quality rating (1–5) and notes.
- Sleep history with 7-day average, latest-30-record average and 7-day quality average.
- Daily habits with configurable target of 1–7 completed days per week.
- Habit editing preserves historical check-ins; archiving retains history.
- Current streak calculation and 7-/30-day check-in counts.
- All information is local and works offline.

## SQLite migration
Database schema version 6 adds:
- `habits.target_days_per_week` (default 7, constrained to 1–7).
- `workouts.sets`, `workouts.reps`, `workouts.rounds` and `workouts.intensity` with validation constraints.
- `sleep_logs.quality` with a 1–5 constraint.

Existing workout, sleep and habit records are preserved. Existing habits receive a 7-day target; new workout metrics and sleep ratings remain null until the user records them.

## Acceptance checks
1. Upgrade a v5 database and verify all existing records remain after migration to v6.
2. Edit the weekly programme; force-stop and reopen the app; verify all seven days persist.
3. Create and edit a workout with sets/reps/rounds/intensity; verify optional fields can be cleared and values persist.
4. Reject workout duration outside 1–1440 minutes, set count outside 1–100, reps outside 1–1000, rounds outside 1–100 and intensity outside 1–10.
5. Create, edit and delete an overnight sleep record; verify end must be after start and not in the future.
6. Save a sleep-quality rating and verify it appears in recovery history.
7. Verify 7-day and latest-30-record sleep averages against hand-calculated sample records.
8. Create a habit with a weekly target, rename it and change its target; confirm old check-ins and streak history remain.
9. Verify check-ins, habit goals, programme and fitness logs work in airplane mode.
10. Verify navy/red theme, large text and narrow-screen scrolling on Android.

## Not a substitute for clinical recovery advice
Sleep quality and intensity are self-reported tracking fields. The app does not diagnose sleep or fitness conditions and does not provide medical advice.
