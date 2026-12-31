# Phase 6: Fitness and habits

## Visual system
Use the shared Material 3 theme (navy #102A56, red #D62839), app bars, cards and standard controls. Fitness is under More; daily habits have a bottom navigation destination. Visual parity still requires an Android screenshot review.

## Starter weekly programme
| Day | Activity | Suggested duration |
| --- | --- | --- |
| Monday | Full-body strength | 40 min |
| Tuesday | Supervised self-defence | 60 min |
| Wednesday | Cardio and mobility | 35 min |
| Thursday | Full-body strength | 40 min |
| Friday | Supervised self-defence | 60 min |
| Saturday | Endurance and flexibility | 45 min |
| Sunday | Rest or easy walk | Optional |

Start below these durations if inactive. Prioritize recovery and gradually increase activity. Self-defence should emphasize awareness, de-escalation and escape, with qualified supervision. Stop exercise for chest pain, faintness or unusual shortness of breath and seek medical help as appropriate.

WHO adult guidance: 150–300 minutes of moderate aerobic activity or 75–150 minutes vigorous activity weekly, plus strength work on at least two days. Count actual aerobic activity, not all class time. https://www.who.int/europe/news-room/fact-sheets/item/physical-activity

## Implemented
- Fitness dashboard and weekly starter schedule.
- Workout logging by activity, date, duration and notes, with edit and delete actions.
- Sleep start/end logging, including overnight sessions; recent sleep history and average duration across the latest 30 valid records.
- Daily habit creation, editing, completion and archiving.
- Consecutive-day streak calculations plus completed check-ins over the last 7 and 30 days.
- Local SQLite storage; no network required.

## Remaining
- Editable weekly programme schedules and habit goals.
- More detailed sleep recovery trends.
- Notifications, backup and export in later phases.
- Android build, visual inspection and device testing.

## Acceptance checks
1. Open More > Fitness & recovery; verify weekly programme and log a workout.
2. Verify today's minutes and history after restart.
3. Log overnight sleep; reject end before start or future end.
4. Create a daily habit, toggle it, restart and verify persistence.
5. Archive a habit and confirm it disappears from active list.
6. Check navy/red theme, small-screen scrolling and text scaling.
